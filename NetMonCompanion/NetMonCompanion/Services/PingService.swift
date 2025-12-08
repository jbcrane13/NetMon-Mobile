//
//  PingService.swift
//  NetMonCompanion
//

import Foundation
import Network

final class PingService: PingServiceProtocol, @unchecked Sendable {
    private let queue: DispatchQueue
    private var activeTasks: [Task<Void, Never>] = []

    init() {
        self.queue = DispatchQueue(label: "com.netmon.pingservice", qos: .userInitiated)
    }

    func ping(host: String, timeout: TimeInterval) async throws -> PingResult {
        let startTime = CFAbsoluteTimeGetCurrent()
        let success = try await tcpPing(host: host, port: 80, timeout: timeout)
        let responseTime = (CFAbsoluteTimeGetCurrent() - startTime) * 1000

        return PingResult(
            host: host,
            sequenceNumber: 1,
            responseTime: success ? responseTime : nil,
            ttl: nil,
            success: success,
            error: success ? nil : "Host unreachable"
        )
    }

    func pingStream(host: String, count: Int?, interval: TimeInterval) -> AsyncThrowingStream<PingResult, Error> {
        let totalCount = count ?? Int.max
        return AsyncThrowingStream { continuation in
            let task = Task {
                for seq in 1...totalCount {
                    if Task.isCancelled { break }
                    do {
                        let startTime = CFAbsoluteTimeGetCurrent()
                        let success = try await self.tcpPing(host: host, port: 80, timeout: 5.0)
                        let responseTime = (CFAbsoluteTimeGetCurrent() - startTime) * 1000

                        let result = PingResult(
                            host: host,
                            sequenceNumber: seq,
                            responseTime: success ? responseTime : nil,
                            ttl: nil,
                            success: success,
                            error: success ? nil : "Timeout"
                        )
                        continuation.yield(result)

                        if seq < totalCount {
                            try await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
                        }
                    } catch {
                        continuation.finish(throwing: error)
                        return
                    }
                }
                continuation.finish()
            }
            activeTasks.append(task)
        }
    }

    func pingWithStatistics(host: String, count: Int) async throws -> PingStatistics {
        var results: [PingResult] = []

        for try await result in pingStream(host: host, count: count, interval: 1.0) {
            results.append(result)
        }

        let successResults = results.filter { $0.success }
        let responseTimes = successResults.compactMap { $0.responseTime }

        let minTime = responseTimes.min()
        let maxTime = responseTimes.max()
        let avgTime = responseTimes.isEmpty ? nil : responseTimes.reduce(0, +) / Double(responseTimes.count)

        var stdDev: Double? = nil
        if let avg = avgTime, responseTimes.count > 1 {
            let variance = responseTimes.map { pow($0 - avg, 2) }.reduce(0, +) / Double(responseTimes.count)
            stdDev = sqrt(variance)
        }

        return PingStatistics(
            host: host,
            packetsSent: results.count,
            packetsReceived: successResults.count,
            packetsLost: results.count - successResults.count,
            minResponseTime: minTime,
            maxResponseTime: maxTime,
            avgResponseTime: avgTime,
            stdDevResponseTime: stdDev,
            results: results
        )
    }

    func checkTCPConnection(host: String, port: Int, timeout: TimeInterval) async throws -> ConnectionResult {
        let startTime = CFAbsoluteTimeGetCurrent()
        let endpoint = NWEndpoint.hostPort(host: NWEndpoint.Host(host), port: NWEndpoint.Port(rawValue: UInt16(port))!)
        let connection = NWConnection(to: endpoint, using: .tcp)

        return try await withCheckedThrowingContinuation { continuation in
            var completed = false
            connection.stateUpdateHandler = { state in
                guard !completed else { return }
                switch state {
                case .ready:
                    completed = true
                    let connectionTime = (CFAbsoluteTimeGetCurrent() - startTime) * 1000
                    connection.cancel()
                    continuation.resume(returning: ConnectionResult(host: host, port: port, success: true, connectionTime: connectionTime))
                case .failed(let error):
                    completed = true
                    connection.cancel()
                    continuation.resume(returning: ConnectionResult(host: host, port: port, success: false, error: error.localizedDescription))
                case .cancelled:
                    if !completed {
                        completed = true
                        continuation.resume(returning: ConnectionResult(host: host, port: port, success: false, error: "Cancelled"))
                    }
                default: break
                }
            }
            connection.start(queue: queue)
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
                guard !completed else { return }
                completed = true
                connection.cancel()
                continuation.resume(returning: ConnectionResult(host: host, port: port, success: false, error: "Timeout"))
            }
        }
    }

    func checkHTTP(url: URL, timeout: TimeInterval) async throws -> HTTPCheckResult {
        let startTime = CFAbsoluteTimeGetCurrent()
        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"
        request.timeoutInterval = timeout

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let responseTime = (CFAbsoluteTimeGetCurrent() - startTime) * 1000

            guard let httpResponse = response as? HTTPURLResponse else {
                return HTTPCheckResult(url: url, success: false, responseTime: responseTime, error: "Invalid response")
            }

            let success = (200..<400).contains(httpResponse.statusCode)
            return HTTPCheckResult(url: url, success: success, statusCode: httpResponse.statusCode, responseTime: responseTime)
        } catch {
            return HTTPCheckResult(url: url, success: false, responseTime: (CFAbsoluteTimeGetCurrent() - startTime) * 1000, error: error.localizedDescription)
        }
    }

    func cancelAll() {
        activeTasks.forEach { $0.cancel() }
        activeTasks.removeAll()
    }

    private func tcpPing(host: String, port: UInt16, timeout: TimeInterval) async throws -> Bool {
        let endpoint = NWEndpoint.hostPort(host: NWEndpoint.Host(host), port: NWEndpoint.Port(rawValue: port) ?? 80)
        let connection = NWConnection(to: endpoint, using: .tcp)

        return try await withCheckedThrowingContinuation { continuation in
            var completed = false
            connection.stateUpdateHandler = { state in
                guard !completed else { return }
                switch state {
                case .ready:
                    completed = true
                    connection.cancel()
                    continuation.resume(returning: true)
                case .failed, .cancelled:
                    completed = true
                    connection.cancel()
                    continuation.resume(returning: false)
                default: break
                }
            }
            connection.start(queue: queue)
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
                guard !completed else { return }
                completed = true
                connection.cancel()
                continuation.resume(returning: false)
            }
        }
    }
}
