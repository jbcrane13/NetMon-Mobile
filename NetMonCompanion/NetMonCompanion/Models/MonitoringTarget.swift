//
//  MonitoringTarget.swift
//  NetMonCompanion
//
//  SwiftData model for monitoring targets
//  Must match macOS NetMon MonitoringTarget structure for sync compatibility
//

import Foundation
import SwiftData

/// A network target to monitor (host, service, etc.)
@Model
final class MonitoringTarget {
    /// Unique identifier
    @Attribute(.unique) var id: UUID

    /// Display name for the target
    var name: String

    /// Hostname or IP address
    var host: String

    /// Port number (optional for ICMP)
    var port: Int?

    /// Protocol to use for monitoring (stored as raw value)
    var protocolType: String

    /// Monitoring interval in seconds
    var intervalSeconds: Int

    /// Whether monitoring is currently enabled
    var isEnabled: Bool

    /// Current status (stored as raw value)
    var status: String

    /// Last time the target was checked
    var lastChecked: Date?

    /// Last successful response time in milliseconds
    var lastResponseTime: Double?

    /// Notes or description
    var notes: String?

    /// Date when the target was created
    var createdAt: Date

    /// Date when the target was last modified
    var modifiedAt: Date

    /// Related statistics
    @Relationship(deleteRule: .cascade, inverse: \TargetStatistics.target)
    var statistics: [TargetStatistics]?

    // MARK: - Computed Properties

    var targetProtocol: TargetProtocol {
        get { TargetProtocol(rawValue: protocolType) ?? .icmp }
        set { protocolType = newValue.rawValue }
    }

    var targetStatus: TargetStatus {
        get { TargetStatus(rawValue: status) ?? .unknown }
        set { status = newValue.rawValue }
    }

    /// Returns formatted response time (e.g., "12.5 ms")
    var formattedResponseTime: String? {
        guard let responseTime = lastResponseTime else { return nil }
        return String(format: "%.1f ms", responseTime)
    }

    /// Returns the full URL for HTTP/HTTPS targets
    var url: URL? {
        switch targetProtocol {
        case .http:
            let portSuffix = port.map { $0 != 80 ? ":\($0)" : "" } ?? ""
            return URL(string: "http://\(host)\(portSuffix)")
        case .https:
            let portSuffix = port.map { $0 != 443 ? ":\($0)" : "" } ?? ""
            return URL(string: "https://\(host)\(portSuffix)")
        default:
            return nil
        }
    }

    /// Returns display string for host:port
    var hostDisplay: String {
        if let port = port {
            return "\(host):\(port)"
        }
        return host
    }

    // MARK: - Initialization

    init(
        id: UUID = UUID(),
        name: String,
        host: String,
        port: Int? = nil,
        protocolType: TargetProtocol = .icmp,
        intervalSeconds: Int = 60,
        isEnabled: Bool = true,
        notes: String? = nil
    ) {
        self.id = id
        self.name = name
        self.host = host
        self.port = port ?? protocolType.defaultPort
        self.protocolType = protocolType.rawValue
        self.intervalSeconds = intervalSeconds
        self.isEnabled = isEnabled
        self.status = TargetStatus.unknown.rawValue
        self.notes = notes
        self.createdAt = Date()
        self.modifiedAt = Date()
    }
}

// MARK: - Hashable Conformance

extension MonitoringTarget: Hashable {
    static func == (lhs: MonitoringTarget, rhs: MonitoringTarget) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - Sample Data

extension MonitoringTarget {
    static var sampleTargets: [MonitoringTarget] {
        [
            {
                let target = MonitoringTarget(
                    name: "Google DNS",
                    host: "8.8.8.8",
                    protocolType: .icmp,
                    intervalSeconds: 30
                )
                target.status = TargetStatus.online.rawValue
                target.lastResponseTime = 12.5
                target.lastChecked = Date()
                return target
            }(),
            {
                let target = MonitoringTarget(
                    name: "Cloudflare DNS",
                    host: "1.1.1.1",
                    protocolType: .icmp,
                    intervalSeconds: 30
                )
                target.status = TargetStatus.online.rawValue
                target.lastResponseTime = 8.2
                target.lastChecked = Date()
                return target
            }(),
            {
                let target = MonitoringTarget(
                    name: "Local Router",
                    host: "192.168.1.1",
                    port: 80,
                    protocolType: .http,
                    intervalSeconds: 60
                )
                target.status = TargetStatus.online.rawValue
                target.lastResponseTime = 2.1
                target.lastChecked = Date()
                return target
            }(),
            {
                let target = MonitoringTarget(
                    name: "Example Website",
                    host: "example.com",
                    port: 443,
                    protocolType: .https,
                    intervalSeconds: 120
                )
                target.status = TargetStatus.degraded.rawValue
                target.lastResponseTime = 250.0
                target.lastChecked = Date()
                return target
            }(),
            {
                let target = MonitoringTarget(
                    name: "Offline Server",
                    host: "10.0.0.99",
                    protocolType: .icmp,
                    intervalSeconds: 60,
                    isEnabled: false
                )
                target.status = TargetStatus.offline.rawValue
                target.lastChecked = Date().addingTimeInterval(-3600)
                return target
            }()
        ]
    }
}
