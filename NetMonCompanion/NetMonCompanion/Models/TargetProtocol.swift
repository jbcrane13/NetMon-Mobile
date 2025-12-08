//
//  TargetProtocol.swift
//  NetMonCompanion
//
//  Protocol types for monitoring targets
//  Must match macOS NetMon TargetProtocol for sync compatibility
//

import Foundation

/// Network protocol used for monitoring a target
enum TargetProtocol: String, Codable, CaseIterable, Identifiable, Sendable {
    case icmp = "ICMP"
    case tcp = "TCP"
    case udp = "UDP"
    case http = "HTTP"
    case https = "HTTPS"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var defaultPort: Int? {
        switch self {
        case .icmp: return nil
        case .tcp: return 80
        case .udp: return 53
        case .http: return 80
        case .https: return 443
        }
    }

    var description: String {
        switch self {
        case .icmp: return "ICMP Ping"
        case .tcp: return "TCP Connection"
        case .udp: return "UDP Packet"
        case .http: return "HTTP Request"
        case .https: return "HTTPS Request"
        }
    }

    var icon: String {
        switch self {
        case .icmp: return "network"
        case .tcp: return "arrow.left.arrow.right"
        case .udp: return "arrow.up.arrow.down"
        case .http: return "globe"
        case .https: return "lock.shield"
        }
    }
}
