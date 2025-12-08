//
//  TargetStatus.swift
//  NetMonCompanion
//
//  Status enum for monitoring targets
//  Must match macOS NetMon TargetStatus for sync compatibility
//

import Foundation
import SwiftUI

/// Current status of a monitoring target
enum TargetStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case online = "Online"
    case offline = "Offline"
    case degraded = "Degraded"
    case unknown = "Unknown"
    case checking = "Checking"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var icon: String {
        switch self {
        case .online: return "checkmark.circle.fill"
        case .offline: return "xmark.circle.fill"
        case .degraded: return "exclamationmark.triangle.fill"
        case .unknown: return "questionmark.circle.fill"
        case .checking: return "arrow.clockwise"
        }
    }

    var color: Color {
        switch self {
        case .online: return .green
        case .offline: return .red
        case .degraded: return .orange
        case .unknown: return .gray
        case .checking: return .blue
        }
    }

    var accessibilityDescription: String {
        switch self {
        case .online: return "Target is online and responding"
        case .offline: return "Target is offline or not responding"
        case .degraded: return "Target is responding but with degraded performance"
        case .unknown: return "Target status is unknown"
        case .checking: return "Checking target status"
        }
    }
}
