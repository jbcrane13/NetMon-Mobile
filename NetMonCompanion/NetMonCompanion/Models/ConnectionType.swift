//
//  ConnectionType.swift
//  NetMonCompanion
//
//  Network connection types for devices
//  Must match macOS NetMon ConnectionType for sync compatibility
//

import Foundation
import SwiftUI

/// Type of network connection
enum ConnectionType: String, Codable, CaseIterable, Identifiable, Sendable {
    case ethernet = "Ethernet"
    case wifi = "Wi-Fi"
    case cellular = "Cellular"
    case vpn = "VPN"
    case unknown = "Unknown"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var icon: String {
        switch self {
        case .ethernet: return "cable.connector"
        case .wifi: return "wifi"
        case .cellular: return "antenna.radiowaves.left.and.right"
        case .vpn: return "lock.shield"
        case .unknown: return "questionmark.circle"
        }
    }

    var color: Color {
        switch self {
        case .ethernet: return .blue
        case .wifi: return .green
        case .cellular: return .orange
        case .vpn: return .purple
        case .unknown: return .gray
        }
    }
}
