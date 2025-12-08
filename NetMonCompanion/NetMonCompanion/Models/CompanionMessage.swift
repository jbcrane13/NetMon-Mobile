//
//  CompanionMessage.swift
//  NetMonCompanion
//
//  Message types and structures for Mac companion communication
//  Must match macOS NetMon CompanionService protocol exactly
//

import Foundation

// MARK: - Message Types

/// Message types for companion communication protocol
/// Must match macOS NetMon CompanionMessageType exactly
enum CompanionMessageType: String, Codable, Sendable {
    case hello = "hello"
    case goodbye = "goodbye"
    case ping = "ping"
    case pong = "pong"
    case getTargets = "get_targets"
    case targets = "targets"
    case getDevices = "get_devices"
    case devices = "devices"
    case getStatistics = "get_statistics"
    case statistics = "statistics"
    case getStatus = "get_status"
    case status = "status"
    case syncTargets = "sync_targets"
    case syncDevices = "sync_devices"
    case syncAck = "sync_ack"
    case error = "error"
}

// MARK: - Message Envelope

/// Base message envelope for all companion communications
struct CompanionMessage: Codable, Sendable {
    let type: CompanionMessageType
    let id: String
    let timestamp: Date
    let payload: Data?

    init(type: CompanionMessageType, payload: Data? = nil) {
        self.type = type
        self.id = UUID().uuidString
        self.timestamp = Date()
        self.payload = payload
    }

    init(type: CompanionMessageType, id: String, payload: Data? = nil) {
        self.type = type
        self.id = id
        self.timestamp = Date()
        self.payload = payload
    }
}

// MARK: - Payload Types

/// Hello message payload - sent on connection
struct HelloPayload: Codable, Sendable {
    let appName: String
    let appVersion: String
    let platform: String
    let deviceName: String
    let capabilities: [String]

    static var iOS: HelloPayload {
        HelloPayload(
            appName: "NetMon Companion",
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0",
            platform: "iOS",
            deviceName: UIDevice.current.name,
            capabilities: ["targets", "devices", "statistics", "sync"]
        )
    }
}

/// Status payload - current monitoring status from Mac
struct StatusPayload: Codable, Sendable {
    let isMonitoring: Bool
    let sessionDuration: TimeInterval
    let onlineTargets: Int
    let offlineTargets: Int
    let totalDevices: Int
    let lastUpdate: Date
}

/// Target data for sync - must match macOS TargetSyncData
struct TargetSyncData: Codable, Sendable {
    let id: UUID
    let name: String
    let host: String
    let port: Int?
    let protocolType: String
    let intervalSeconds: Int
    let isEnabled: Bool
    let status: String
    let lastResponseTime: Double?
    let lastChecked: Date?

    /// Create from MonitoringTarget model
    init(from target: MonitoringTarget) {
        self.id = target.id
        self.name = target.name
        self.host = target.host
        self.port = target.port
        self.protocolType = target.protocolType
        self.intervalSeconds = target.intervalSeconds
        self.isEnabled = target.isEnabled
        self.status = target.status
        self.lastResponseTime = target.lastResponseTime
        self.lastChecked = target.lastChecked
    }

    /// Convert to MonitoringTarget model
    func toModel() -> MonitoringTarget {
        let target = MonitoringTarget(
            id: id,
            name: name,
            host: host,
            port: port,
            protocolType: TargetProtocol(rawValue: protocolType) ?? .icmp,
            intervalSeconds: intervalSeconds,
            isEnabled: isEnabled
        )
        target.status = status
        target.lastResponseTime = lastResponseTime
        target.lastChecked = lastChecked
        return target
    }
}

/// Device data for sync - must match macOS DeviceSyncData
struct DeviceSyncData: Codable, Sendable {
    let id: UUID
    let ipAddress: String
    let macAddress: String?
    let hostname: String?
    let vendor: String?
    let deviceType: String
    let name: String
    let notes: String?
    let isOnline: Bool
    let lastSeen: Date?

    /// Create from LocalDevice model
    init(from device: LocalDevice) {
        self.id = device.id
        self.ipAddress = device.ipAddress
        self.macAddress = device.macAddress
        self.hostname = device.hostname
        self.vendor = device.vendor
        self.deviceType = device.deviceTypeRaw
        self.name = device.name
        self.notes = device.notes
        self.isOnline = device.isOnline
        self.lastSeen = device.lastSeen
    }

    /// Convert to LocalDevice model
    func toModel() -> LocalDevice {
        let device = LocalDevice(
            id: id,
            name: name,
            hostname: hostname,
            ipAddress: ipAddress,
            macAddress: macAddress,
            deviceType: DeviceType(rawValue: deviceType) ?? .unknown,
            vendor: vendor
        )
        device.notes = notes
        device.isOnline = isOnline
        device.lastSeen = lastSeen
        return device
    }
}

/// Statistics data for sync - must match macOS StatisticsSyncData
struct StatisticsSyncData: Codable, Sendable {
    let targetId: UUID
    let periodStart: Date
    let periodEnd: Date
    let periodType: String
    let totalChecks: Int
    let successfulChecks: Int
    let failedChecks: Int
    let averageResponseTime: Double?
    let minResponseTime: Double?
    let maxResponseTime: Double?
    let uptime: Double
}

/// Error payload
struct ErrorPayload: Codable, Sendable {
    let code: Int
    let message: String
}

// MARK: - Import UIKit for device name

import UIKit
