//
//  PingServiceProtocol.swift
//  NetMonCompanion
//
//  Protocol for ping/connectivity testing services
//

import Foundation

// MARK: - Protocol Definition

/// Protocol for ping and connectivity testing
protocol PingServiceProtocol: Sendable {
    /// Perform a single ping to a host
    func ping(host: String, timeout: TimeInterval) async throws -> PingResult

    /// Perform continuous pings with results streamed
    func pingStream(host: String, count: Int?, interval: TimeInterval) -> AsyncThrowingStream<PingResult, Error>

    /// Perform batch ping and return statistics
    func pingWithStatistics(host: String, count: Int) async throws -> PingStatistics

    /// Check TCP connectivity to a host:port
    func checkTCPConnection(host: String, port: Int, timeout: TimeInterval) async throws -> ConnectionResult

    /// Check HTTP/HTTPS endpoint
    func checkHTTP(url: URL, timeout: TimeInterval) async throws -> HTTPCheckResult

    /// Cancel all active pings
    func cancelAll()
}

// MARK: - Ping Result

/// Result of a single ping attempt
struct PingResult: Sendable, Identifiable {
    let id: UUID
    let host: String
    let sequenceNumber: Int
    let responseTime: Double?  // milliseconds
    let ttl: Int?
    let success: Bool
    let error: String?
    let timestamp: Date

    init(
        id: UUID = UUID(),
        host: String,
        sequenceNumber: Int,
        responseTime: Double? = nil,
        ttl: Int? = nil,
        success: Bool,
        error: String? = nil,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.host = host
        self.sequenceNumber = sequenceNumber
        self.responseTime = responseTime
        self.ttl = ttl
        self.success = success
        self.error = error
        self.timestamp = timestamp
    }

    /// Formatted response time string
    var formattedResponseTime: String {
        guard let time = responseTime else { return "N/A" }
        return String(format: "%.1f ms", time)
    }
}

// MARK: - Ping Statistics

/// Statistics from multiple ping attempts
struct PingStatistics: Sendable {
    let host: String
    let packetsSent: Int
    let packetsReceived: Int
    let packetsLost: Int
    let minResponseTime: Double?
    let maxResponseTime: Double?
    let avgResponseTime: Double?
    let stdDevResponseTime: Double?
    let results: [PingResult]

    /// Packet loss percentage
    var packetLoss: Double {
        guard packetsSent > 0 else { return 0 }
        return Double(packetsLost) / Double(packetsSent) * 100
    }

    /// Formatted statistics string
    var summary: String {
        let loss = String(format: "%.1f%%", packetLoss)
        let avg = avgResponseTime.map { String(format: "%.1f ms", $0) } ?? "N/A"
        return "\(packetsReceived)/\(packetsSent) received, \(loss) loss, avg \(avg)"
    }
}

// MARK: - Connection Result

/// Result of a TCP connection check
struct ConnectionResult: Sendable {
    let host: String
    let port: Int
    let success: Bool
    let connectionTime: Double?  // milliseconds
    let error: String?
    let timestamp: Date

    init(
        host: String,
        port: Int,
        success: Bool,
        connectionTime: Double? = nil,
        error: String? = nil,
        timestamp: Date = Date()
    ) {
        self.host = host
        self.port = port
        self.success = success
        self.connectionTime = connectionTime
        self.error = error
        self.timestamp = timestamp
    }

    /// Formatted connection time
    var formattedConnectionTime: String {
        guard let time = connectionTime else { return "N/A" }
        return String(format: "%.1f ms", time)
    }
}

// MARK: - HTTP Check Result

/// Result of an HTTP/HTTPS check
struct HTTPCheckResult: Sendable {
    let url: URL
    let success: Bool
    let statusCode: Int?
    let responseTime: Double?  // milliseconds
    let contentLength: Int64?
    let error: String?
    let timestamp: Date

    init(
        url: URL,
        success: Bool,
        statusCode: Int? = nil,
        responseTime: Double? = nil,
        contentLength: Int64? = nil,
        error: String? = nil,
        timestamp: Date = Date()
    ) {
        self.url = url
        self.success = success
        self.statusCode = statusCode
        self.responseTime = responseTime
        self.contentLength = contentLength
        self.error = error
        self.timestamp = timestamp
    }

    /// Whether the status code indicates success (2xx)
    var isSuccessStatus: Bool {
        guard let code = statusCode else { return false }
        return (200..<300).contains(code)
    }

    /// Formatted response time
    var formattedResponseTime: String {
        guard let time = responseTime else { return "N/A" }
        return String(format: "%.1f ms", time)
    }
}

// MARK: - Ping Errors

/// Errors from ping operations
enum PingError: Error, LocalizedError, Sendable {
    case invalidHost
    case timeout
    case networkUnavailable
    case hostUnreachable
    case permissionDenied
    case cancelled
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .invalidHost: return "Invalid host address"
        case .timeout: return "Request timed out"
        case .networkUnavailable: return "Network unavailable"
        case .hostUnreachable: return "Host unreachable"
        case .permissionDenied: return "Permission denied"
        case .cancelled: return "Operation cancelled"
        case .unknown(let msg): return msg
        }
    }
}
