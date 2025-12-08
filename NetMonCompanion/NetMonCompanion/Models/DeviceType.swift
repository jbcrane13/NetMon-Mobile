//
//  DeviceType.swift
//  NetMonCompanion
//
//  Device type classifications for discovered devices
//  Must match macOS NetMon DeviceType for sync compatibility
//

import Foundation
import SwiftUI

/// Type of network device
enum DeviceType: String, Codable, CaseIterable, Identifiable, Sendable {
    case unknown = "Unknown"
    case computer = "Computer"
    case laptop = "Laptop"
    case phone = "Phone"
    case tablet = "Tablet"
    case router = "Router"
    case accessPoint = "Access Point"
    case printer = "Printer"
    case server = "Server"
    case iotDevice = "IoT Device"
    case smartTV = "Smart TV"
    case gameConsole = "Game Console"
    case networkStorage = "Network Storage"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var icon: String {
        switch self {
        case .unknown: return "questionmark.circle"
        case .computer: return "desktopcomputer"
        case .laptop: return "laptopcomputer"
        case .phone: return "iphone"
        case .tablet: return "ipad"
        case .router: return "wifi.router"
        case .accessPoint: return "wifi"
        case .printer: return "printer"
        case .server: return "server.rack"
        case .iotDevice: return "sensor"
        case .smartTV: return "tv"
        case .gameConsole: return "gamecontroller"
        case .networkStorage: return "externaldrive.connected.to.line.below"
        }
    }

    var color: Color {
        switch self {
        case .router, .accessPoint: return .blue
        case .computer, .laptop, .server: return .purple
        case .phone, .tablet: return .green
        case .printer: return .orange
        case .smartTV, .gameConsole: return .pink
        case .iotDevice: return .cyan
        case .networkStorage: return .indigo
        case .unknown: return .gray
        }
    }
}
