//
//  NetworkServiceProtocol.swift
//  NetMonCompanion
//
//  Protocol for network status and connectivity services
//

import Foundation
import Network

// MARK: - Protocol Definition

/// Protocol for network status and connectivity services
protocol NetworkServiceProtocol: Sendable {
    /// Get current network status
    func getCurrentStatus() async throws -> NetworkStatus

    /// Get WiFi information (if connected to WiFi)
    func getWiFiInfo() async throws -> WiFiInfo?

    /// Measure gateway latency
    func getGatewayLatency() async throws -> Double?

    /// Get public IP address
    func getPublicIP() async throws -> String?

    /// Get local IP address
    func getLocalIP() -> String?

    /// Get gateway IP address
    func getGatewayIP() -> String?

    /// Start monitoring network path changes
    func startMonitoring()

    /// Stop monitoring network path changes
    func stopMonitoring()

    /// Current path status
    var pathStatus: NWPath.Status { get }

    /// Whether currently connected
    var isConnected: Bool { get }
}

// MARK: - Data Types

/// Current network status information
struct NetworkStatus: Sendable, Equatable {
    let connectionType: ConnectionType
    let isConnected: Bool
    let ssid: String?
    let signalStrength: Int?
    let gatewayIP: String?
    let publicIP: String?
    let localIP: String?
    let dnsServers: [String]?
    let updatedAt: Date

    static var unknown: NetworkStatus {
        NetworkStatus(
            connectionType: .unknown,
            isConnected: false,
            ssid: nil,
            signalStrength: nil,
            gatewayIP: nil,
            publicIP: nil,
            localIP: nil,
            dnsServers: nil,
            updatedAt: Date()
        )
    }
}

/// WiFi network information
struct WiFiInfo: Sendable, Equatable {
    let ssid: String
    let bssid: String?
    let signalStrength: Int?
    let channel: Int?
    let securityType: String?
    let noiseLevel: Int?

    /// Signal quality as a percentage (0-100)
    var signalQuality: Int {
        guard let strength = signalStrength else { return 0 }
        // Convert dBm to percentage (typical range: -90 to -30 dBm)
        let clamped = max(-90, min(-30, strength))
        return Int((Double(clamped + 90) / 60.0) * 100)
    }

    /// Signal quality description
    var qualityDescription: String {
        let quality = signalQuality
        switch quality {
        case 80...100: return "Excellent"
        case 60..<80: return "Good"
        case 40..<60: return "Fair"
        case 20..<40: return "Poor"
        default: return "Very Poor"
        }
    }
}

// MARK: - Connection Mode

/// App connection mode
enum ConnectionMode: String, Codable, Sendable {
    case standalone = "Standalone"
    case paired = "Paired"
    case remote = "Remote"

    var description: String {
        switch self {
        case .standalone: return "Using on-device network analysis"
        case .paired: return "Connected to Mac on local network"
        case .remote: return "Connected to Mac via CloudKit"
        }
    }

    var icon: String {
        switch self {
        case .standalone: return "iphone"
        case .paired: return "link"
        case .remote: return "cloud"
        }
    }
}

// MARK: - Mac Connection Status

/// Status of connection to Mac companion
enum MacConnectionStatus: Equatable, Sendable {
    case disconnected
    case discovering
    case connecting
    case connected
    case error(String)

    var description: String {
        switch self {
        case .disconnected: return "Not connected"
        case .discovering: return "Searching for Mac..."
        case .connecting: return "Connecting..."
        case .connected: return "Connected"
        case .error(let message): return "Error: \(message)"
        }
    }

    var icon: String {
        switch self {
        case .disconnected: return "link.badge.plus"
        case .discovering: return "magnifyingglass"
        case .connecting: return "arrow.triangle.2.circlepath"
        case .connected: return "link"
        case .error: return "exclamationmark.triangle"
        }
    }

    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }
}
