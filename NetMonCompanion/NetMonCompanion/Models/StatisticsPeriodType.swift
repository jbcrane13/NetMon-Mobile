//
//  StatisticsPeriodType.swift
//  NetMonCompanion
//
//  Time period types for aggregated statistics
//

import Foundation

/// Time period for aggregated statistics
enum StatisticsPeriodType: String, Codable, CaseIterable, Identifiable, Sendable {
    case hourly = "Hourly"
    case daily = "Daily"
    case weekly = "Weekly"
    case monthly = "Monthly"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var duration: TimeInterval {
        switch self {
        case .hourly: return 3600
        case .daily: return 86400
        case .weekly: return 604800
        case .monthly: return 2592000  // 30 days
        }
    }
}
