//
//  CompanionClientService.swift
//  NetMonCompanion
//

import Foundation
import Network
import UIKit

@Observable
final class CompanionClientService: CompanionServiceProtocol, @unchecked Sendable {
    private var connection: NWConnection?
    private var browser: NWBrowser?
    private let queue: DispatchQueue
    private var receiveBuffer = Data()
    private var pendingRequests: [String: CheckedContinuation<CompanionMessage, Error>] = [:]

    private(set) var connectionState: ConnectionState = .disconnected
    private(set) var discoveredMacs: [DiscoveredMac] = []

    var isConnected: Bool { connectionState.isConnected }

    init() { self.queue = DispatchQueue(label: "com.netmon.companion", qos: .userInitiated) }
    deinit { disconnect() }

    func startDiscovery() async {
        connectionState = .discovering
        discoveredMacs = []

        let descriptor = NWBrowser.Descriptor.bonjour(type: CompanionConstants.serviceType, domain: "local.")
        let parameters = NWParameters()
        parameters.includePeerToPeer = true
        let browser = NWBrowser(for: descriptor, using: parameters)
        self.browser = browser

        browser.browseResultsChangedHandler = { [weak self] results, changes in
            guard let self = self else { return }
            for change in changes {
                if case .added(let result) = change {
                    if case let .service(name, _, _, _) = result.endpoint {
                        let mac = DiscoveredMac(name: name, endpoint: result.endpoint)
                        if !self.discoveredMacs.contains(where: { $0.name == name }) {
                            self.discoveredMacs.append(mac)
                        }
                    }
                }
            }
        }

        browser.start(queue: queue)
    }

    func stopDiscovery() {
        browser?.cancel()
        browser = nil
        if case .discovering = connectionState {
            connectionState = .disconnected
        }
    }

    func connect(to endpoint: NWEndpoint) async throws {
        stopDiscovery()
        connectionState = .connecting

        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = true
        let connection = NWConnection(to: endpoint, using: parameters)
        self.connection = connection

        var macName = "Mac"
        if case let .service(name, _, _, _) = endpoint {
            macName = name
        }

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            var completed = false
            connection.stateUpdateHandler = { [weak self] state in
                guard let self = self, !completed else { return }
                switch state {
                case .ready:
                    completed = true
                    self.connectionState = .connected(macName: macName)
                    self.startReceiving()
                    continuation.resume()
                case .failed(let error):
                    completed = true
                    self.connectionState = .error(error.localizedDescription)
                    continuation.resume(throwing: error)
                case .cancelled:
                    if !completed {
                        completed = true
                        self.connectionState = .disconnected
                        continuation.resume(throwing: CompanionError.connectionFailed("Cancelled"))
                    }
                default: break
                }
            }
            connection.start(queue: self.queue)

            DispatchQueue.global().asyncAfter(deadline: .now() + CompanionConstants.requestTimeout) { [weak self] in
                guard !completed else { return }
                completed = true
                self?.connection?.cancel()
                self?.connectionState = .error("Connection timeout")
                continuation.resume(throwing: CompanionError.timeout)
            }
        }

        try await sendHello()
    }

    func disconnect() {
        if isConnected {
            Task { try? await sendGoodbye() }
        }
        connection?.cancel()
        connection = nil
        connectionState = .disconnected
        receiveBuffer.removeAll()
        pendingRequests.values.forEach { $0.resume(throwing: CompanionError.notConnected) }
        pendingRequests.removeAll()
    }

    func requestTargets() async throws -> [TargetSyncData] {
        let request = CompanionMessage(type: .getTargets)
        let response = try await sendAndWait(request)
        guard response.type == .targets, let payload = response.payload else {
            throw CompanionError.invalidResponse
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([TargetSyncData].self, from: payload)
    }

    func requestDevices() async throws -> [DeviceSyncData] {
        let request = CompanionMessage(type: .getDevices)
        let response = try await sendAndWait(request)
        guard response.type == .devices, let payload = response.payload else {
            throw CompanionError.invalidResponse
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([DeviceSyncData].self, from: payload)
    }

    func requestStatistics(targetIds: [UUID]?) async throws -> [StatisticsSyncData] {
        var requestPayload: [String: Any] = [:]
        if let ids = targetIds {
            requestPayload["targetIds"] = ids.map { $0.uuidString }
        }
        let payload = requestPayload.isEmpty ? nil : try JSONSerialization.data(withJSONObject: requestPayload)
        let request = CompanionMessage(type: .getStatistics, payload: payload)
        let response = try await sendAndWait(request)
        guard response.type == .statistics, let p = response.payload else {
            throw CompanionError.invalidResponse
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([StatisticsSyncData].self, from: p)
    }

    func requestStatus() async throws -> StatusPayload {
        let request = CompanionMessage(type: .getStatus)
        let response = try await sendAndWait(request)
        guard response.type == .status, let payload = response.payload else {
            throw CompanionError.invalidResponse
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(StatusPayload.self, from: payload)
    }

    func syncTargets(_ targets: [TargetSyncData]) async throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let payload = try encoder.encode(targets)
        let message = CompanionMessage(type: .syncTargets, payload: payload)
        let response = try await sendAndWait(message)
        guard response.type == .syncAck else {
            throw CompanionError.invalidResponse
        }
    }

    func syncDevices(_ devices: [DeviceSyncData]) async throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let payload = try encoder.encode(devices)
        let message = CompanionMessage(type: .syncDevices, payload: payload)
        let response = try await sendAndWait(message)
        guard response.type == .syncAck else {
            throw CompanionError.invalidResponse
        }
    }

    // MARK: - Private

    private func sendAndWait(_ message: CompanionMessage) async throws -> CompanionMessage {
        try await send(message)
        return try await withCheckedThrowingContinuation { continuation in
            pendingRequests[message.id] = continuation
            DispatchQueue.global().asyncAfter(deadline: .now() + CompanionConstants.requestTimeout) { [weak self] in
                if let cont = self?.pendingRequests.removeValue(forKey: message.id) {
                    cont.resume(throwing: CompanionError.timeout)
                }
            }
        }
    }

    private func send(_ message: CompanionMessage) async throws {
        guard isConnected, let connection = connection else {
            throw CompanionError.notConnected
        }
        let data = try encodeMessage(message)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            connection.send(content: data, completion: .contentProcessed { error in
                if let error = error { continuation.resume(throwing: error) }
                else { continuation.resume() }
            })
        }
    }

    private func sendHello() async throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let payload = try encoder.encode(HelloPayload.iOS)
        let message = CompanionMessage(type: .hello, payload: payload)
        try await send(message)
    }

    private func sendGoodbye() async throws {
        let message = CompanionMessage(type: .goodbye)
        try await send(message)
    }

    private func startReceiving() {
        guard let connection = connection else { return }
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] content, _, isComplete, error in
            guard let self = self else { return }
            if let data = content {
                self.receiveBuffer.append(data)
                self.processReceiveBuffer()
            }
            if error != nil || isComplete {
                self.connectionState = .disconnected
                return
            }
            self.startReceiving()
        }
    }

    private func processReceiveBuffer() {
        while receiveBuffer.count >= 4 {
            let length = receiveBuffer.prefix(4).withUnsafeBytes { $0.load(as: UInt32.self).bigEndian }
            let totalLength = 4 + Int(length)
            guard receiveBuffer.count >= totalLength else { break }
            let messageData = receiveBuffer.subdata(in: 4..<totalLength)
            receiveBuffer.removeFirst(totalLength)

            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            if let message = try? decoder.decode(CompanionMessage.self, from: messageData) {
                handleMessage(message)
            }
        }
    }

    private func handleMessage(_ message: CompanionMessage) {
        if let cont = pendingRequests.removeValue(forKey: message.id) {
            cont.resume(returning: message)
            return
        }
        if message.type == .ping {
            Task {
                try? await send(CompanionMessage(type: .pong, id: message.id))
            }
        }
    }

    private func encodeMessage(_ message: CompanionMessage) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let jsonData = try encoder.encode(message)
        var length = UInt32(jsonData.count).bigEndian
        var data = Data(bytes: &length, count: 4)
        data.append(jsonData)
        return data
    }
}
