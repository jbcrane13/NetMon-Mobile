//
//  TargetStatistics.swift
//  NetMonCompanion
//
//  SwiftData model for aggregated target statistics
//

import Foundation
import SwiftData

/// Aggregated statistics for a monitoring target over a time period
@Model
final class TargetStatistics {
    /// Unique identifier
    @Attribute(.unique) var id: UUID

    /// Start of the period
    var periodStart: Date

    /// End of the period
    var periodEnd: Date

    /// Type of period (stored as raw value)
    var periodTypeRaw: String

    /// Total number of checks in this period
    var totalChecks: Int

    /// Number of successful checks
    var successfulChecks: Int

    /// Number of failed checks
    var failedChecks: Int

    /// Average response time in milliseconds
    var averageResponseTime: Double?

    /// Minimum response time in milliseconds
    var minResponseTime: Double?

    /// Maximum response time in milliseconds
    var maxResponseTime: Double?

    /// 95th percentile response time
    var p95ResponseTime: Double?

    /// Standard deviation of response times
    var stdDevResponseTime: Double?

    /// Parent target relationship
    @Relationship var target: MonitoringTarget?

    // MARK: - Computed Properties

    var periodType: StatisticsPeriodType {
        get { StatisticsPeriodType(rawValue: periodTypeRaw) ?? .hourly }
        set { periodTypeRaw = newValue.rawValue }
    }

    /// Uptime percentage (0.0 to 1.0)
    var uptime: Double {
        guard totalChecks > 0 else { return 0 }
        return Double(successfulChecks) / Double(totalChecks)
    }

    /// Formatted uptime percentage string (e.g., "99.5%")
    var formattedUptime: String {
        String(format: "%.1f%%", uptime * 100)
    }

    /// Formatted average response time
    var formattedAverageResponseTime: String? {
        guard let avg = averageResponseTime else { return nil }
        return String(format: "%.1f ms", avg)
    }

    /// Duration of this statistics period
    var duration: TimeInterval {
        periodEnd.timeIntervalSince(periodStart)
    }

    // MARK: - Initialization

    init(
        id: UUID = UUID(),
        periodStart: Date,
        periodEnd: Date,
        periodType: StatisticsPeriodType = .hourly,
        target: MonitoringTarget? = nil
    ) {
        self.id = id
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.periodTypeRaw = periodType.rawValue
        self.totalChecks = 0
        self.successfulChecks = 0
        self.failedChecks = 0
        self.target = target
    }

    // MARK: - Methods

    /// Record a check result
    func recordCheck(success: Bool, responseTime: Double?) {
        totalChecks += 1
        if success {
            successfulChecks += 1
        } else {
            failedChecks += 1
        }

        guard let responseTime = responseTime else { return }

        // Update min/max
        if let currentMin = minResponseTime {
            minResponseTime = min(currentMin, responseTime)
        } else {
            minResponseTime = responseTime
        }

        if let currentMax = maxResponseTime {
            maxResponseTime = max(currentMax, responseTime)
        } else {
            maxResponseTime = responseTime
        }

        // Update running average
        if let currentAvg = averageResponseTime {
            let count = Double(successfulChecks)
            averageResponseTime = currentAvg + (responseTime - currentAvg) / count
        } else {
            averageResponseTime = responseTime
        }
    }
}

// MARK: - Sample Data

extension TargetStatistics {
    static func sampleStatistics(for target: MonitoringTarget) -> [TargetStatistics] {
        let now = Date()
        return (0..<24).map { hoursAgo in
            let end = now.addingTimeInterval(-Double(hoursAgo) * 3600)
            let start = end.addingTimeInterval(-3600)
            let stats = TargetStatistics(
                periodStart: start,
                periodEnd: end,
                periodType: .hourly,
                target: target
            )
            stats.totalChecks = 60
            stats.successfulChecks = Int.random(in: 55...60)
            stats.failedChecks = stats.totalChecks - stats.successfulChecks
            stats.averageResponseTime = Double.random(in: 5...50)
            stats.minResponseTime = Double.random(in: 1...10)
            stats.maxResponseTime = Double.random(in: 50...200)
            return stats
        }
    }
}
