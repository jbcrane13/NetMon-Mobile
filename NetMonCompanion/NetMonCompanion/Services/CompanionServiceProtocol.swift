//
//  CompanionServiceProtocol.swift
//  NetMonCompanion
//
//  Protocol for Mac companion communication service
//

import Foundation
import Network

// MARK: - Protocol Definition

/// Protocol for Mac companion communication service
protocol CompanionServiceProtocol: Sendable {
    /// Start discovering NetMon Mac apps on the local network
    func startDiscovery() async

    /// Stop discovery
    func stopDiscovery()

    /// Connect to a discovered Mac
    func connect(to endpoint: NWEndpoint) async throws

    /// Disconnect from Mac
    func disconnect()

    /// Whether currently connected to a Mac
    var isConnected: Bool { get }

    /// Current connection state
    var connectionState: ConnectionState { get }

    /// List of discovered Macs on the network
    var discoveredMacs: [DiscoveredMac] { get }

    /// Request monitoring targets from Mac
    func requestTargets() async throws -> [TargetSyncData]

    /// Request local devices from Mac
    func requestDevices() async throws -> [DeviceSyncData]

    /// Request statistics from Mac (optionally filter by target IDs)
    func requestStatistics(targetIds: [UUID]?) async throws -> [StatisticsSyncData]

    /// Request current status from Mac
    func requestStatus() async throws -> StatusPayload

    /// Sync targets to Mac
    func syncTargets(_ targets: [TargetSyncData]) async throws

    /// Sync devices to Mac (name/notes only)
    func syncDevices(_ devices: [DeviceSyncData]) async throws
}

// MARK: - Connection State

/// State of companion connection
enum ConnectionState: Equatable, Sendable {
    case disconnected
    case discovering
    case connecting
    case connected(macName: String)
    case error(String)

    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }

    var description: String {
        switch self {
        case .disconnected: return "Not connected"
        case .discovering: return "Searching..."
        case .connecting: return "Connecting..."
        case .connected(let name): return "Connected to \(name)"
        case .error(let msg): return "Error: \(msg)"
        }
    }
}

// MARK: - Discovered Mac

/// A discovered NetMon Mac on the network
struct DiscoveredMac: Identifiable, Hashable, Sendable {
    let id: UUID
    let name: String
    let endpoint: NWEndpoint
    let txtRecord: NWTXTRecord?

    init(id: UUID = UUID(), name: String, endpoint: NWEndpoint, txtRecord: NWTXTRecord? = nil) {
        self.id = id
        self.name = name
        self.endpoint = endpoint
        self.txtRecord = txtRecord
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: DiscoveredMac, rhs: DiscoveredMac) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Companion Errors

/// Errors from companion service
enum CompanionError: Error, LocalizedError, Sendable {
    case timeout
    case invalidResponse
    case notConnected
    case connectionFailed(String)
    case encodingFailed
    case decodingFailed(String)
    case serverError(code: Int, message: String)

    var errorDescription: String? {
        switch self {
        case .timeout:
            return "Request timed out"
        case .invalidResponse:
            return "Invalid response from Mac"
        case .notConnected:
            return "Not connected to Mac"
        case .connectionFailed(let msg):
            return "Connection failed: \(msg)"
        case .encodingFailed:
            return "Failed to encode message"
        case .decodingFailed(let msg):
            return "Failed to decode response: \(msg)"
        case .serverError(let code, let message):
            return "Server error (\(code)): \(message)"
        }
    }
}

// MARK: - Service Constants

/// Constants for companion service
enum CompanionConstants {
    /// Bonjour service type for NetMon
    static let serviceType = "_netmon._tcp"

    /// Default port
    static let servicePort: UInt16 = 8849

    /// Request timeout in seconds
    static let requestTimeout: TimeInterval = 30

    /// Keep-alive interval in seconds
    static let keepAliveInterval: TimeInterval = 30

    /// Reconnection delay in seconds
    static let reconnectionDelay: TimeInterval = 5
}
