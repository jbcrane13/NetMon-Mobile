//
//  DiscoveryService.swift
//  NetMonCompanion
//

import Foundation
import Network

final class DiscoveryService: DiscoveryServiceProtocol, @unchecked Sendable {
    private var browser: NWBrowser?
    private let queue: DispatchQueue
    private var _isDiscovering = false

    var isDiscovering: Bool { _isDiscovering }

    init() {
        self.queue = DispatchQueue(label: "com.netmon.discovery", qos: .userInitiated)
    }

    deinit { cancelDiscovery() }

    func discoverDevices() async throws -> [LocalDevice] {
        // Basic device discovery - would scan network range
        return []
    }

    func discoverDevicesWithProgress(onProgress: @escaping @Sendable (DiscoveryProgress) -> Void) async throws -> [LocalDevice] {
        _isDiscovering = true
        defer { _isDiscovering = false }

        onProgress(DiscoveryProgress(phase: .scanning, current: 0, total: 100, message: "Starting scan..."))

        // Would implement actual network scanning here
        try await Task.sleep(nanoseconds: 1_000_000_000)

        onProgress(DiscoveryProgress(phase: .complete, current: 100, total: 100, message: "Scan complete"))

        return []
    }

    func discoverBonjourServices(type: String) async throws -> [BonjourService] {
        _isDiscovering = true
        var services: [BonjourService] = []

        let descriptor = NWBrowser.Descriptor.bonjour(type: type, domain: "local.")
        let parameters = NWParameters()
        parameters.includePeerToPeer = true
        let browser = NWBrowser(for: descriptor, using: parameters)
        self.browser = browser

        return try await withCheckedThrowingContinuation { continuation in
            browser.stateUpdateHandler = { state in
                switch state {
                case .failed(let error):
                    self._isDiscovering = false
                    continuation.resume(throwing: error)
                default: break
                }
            }

            browser.browseResultsChangedHandler = { results, changes in
                for change in changes {
                    if case .added(let result) = change {
                        if case let .service(name, type, domain, _) = result.endpoint {
                            let service = BonjourService(name: name, type: type, domain: domain)
                            services.append(service)
                        }
                    }
                }
            }

            browser.start(queue: self.queue)

            // Timeout after 5 seconds
            DispatchQueue.global().asyncAfter(deadline: .now() + 5) {
                self.browser?.cancel()
                self._isDiscovering = false
                continuation.resume(returning: services)
            }
        }
    }

    func resolveHostname(for ipAddress: String) async throws -> String? {
        return await withCheckedContinuation { continuation in
            var hints = addrinfo()
            hints.ai_family = AF_INET
            hints.ai_flags = AI_NUMERICHOST

            var result: UnsafeMutablePointer<addrinfo>?
            guard getaddrinfo(ipAddress, nil, &hints, &result) == 0, let addrInfo = result else {
                continuation.resume(returning: nil)
                return
            }
            defer { freeaddrinfo(result) }

            var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(addrInfo.pointee.ai_addr, socklen_t(addrInfo.pointee.ai_addrlen),
                           &hostname, socklen_t(hostname.count), nil, 0, 0) == 0 {
                continuation.resume(returning: String(cString: hostname))
            } else {
                continuation.resume(returning: nil)
            }
        }
    }

    func getMacAddress(for ipAddress: String) async throws -> String? {
        // iOS doesn't provide direct access to ARP table
        return nil
    }

    func lookupVendor(macAddress: String) -> String? {
        // Would implement OUI lookup here
        return nil
    }

    func cancelDiscovery() {
        browser?.cancel()
        browser = nil
        _isDiscovering = false
    }
}

// MARK: - NetMonDiscoveryService

final class NetMonDiscoveryService: @unchecked Sendable {
    private var browser: NWBrowser?
    private let queue: DispatchQueue
    private var discoveredMacs: [String: DiscoveredMac] = [:]

    init() { self.queue = DispatchQueue(label: "com.netmon.macdiscovery", qos: .userInitiated) }
    deinit { stopDiscovery() }

    func discoverMacs(timeout: TimeInterval = 10.0) -> AsyncThrowingStream<DiscoveredMac, Error> {
        AsyncThrowingStream { continuation in
            let descriptor = NWBrowser.Descriptor.bonjour(type: CompanionConstants.serviceType, domain: "local.")
            let parameters = NWParameters()
            parameters.includePeerToPeer = true
            let browser = NWBrowser(for: descriptor, using: parameters)
            self.browser = browser

            browser.stateUpdateHandler = { state in
                switch state {
                case .failed(let error): continuation.finish(throwing: error)
                case .cancelled: continuation.finish()
                default: break
                }
            }

            browser.browseResultsChangedHandler = { [weak self] results, changes in
                guard let self = self else { return }
                for change in changes {
                    if case .added(let result) = change {
                        if case let .service(name, _, _, _) = result.endpoint {
                            let mac = DiscoveredMac(name: name, endpoint: result.endpoint)
                            self.discoveredMacs[name] = mac
                            continuation.yield(mac)
                        }
                    }
                }
            }

            browser.start(queue: self.queue)

            Task {
                try await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
                self.stopDiscovery()
                continuation.finish()
            }
        }
    }

    func stopDiscovery() {
        browser?.cancel()
        browser = nil
    }

    var currentMacs: [DiscoveredMac] { Array(discoveredMacs.values) }
}
