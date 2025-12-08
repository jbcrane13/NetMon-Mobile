# Technical Design: NetMon Companion for iOS

## Overview

This document provides the detailed technical design for the NetMon Companion iOS app, ensuring full compatibility with the macOS NetMon application.

---

## 1. Architecture Overview

### 1.1 Architecture Pattern: MVVM + Services

```
+------------------------------------------------------------------+
|                        VIEW LAYER (SwiftUI)                       |
|  +--------------------+  +--------------------+  +-------------+  |
|  | DashboardView      |  | NetworkMapView     |  | ToolsView   |  |
|  | - GlassCards       |  | - RadialLayout     |  | - ToolGrid  |  |
|  +--------------------+  +--------------------+  +-------------+  |
+------------------------------------------------------------------+
                               |
                               v
+------------------------------------------------------------------+
|                     VIEWMODEL LAYER (@Observable)                 |
|  +--------------------+  +--------------------+  +-------------+  |
|  | DashboardViewModel |  | MapViewModel       |  | ToolsVM     |  |
|  | - networkStatus    |  | - devices          |  | - results   |  |
|  | - connectionMode   |  | - layout           |  | - running   |  |
|  +--------------------+  +--------------------+  +-------------+  |
+------------------------------------------------------------------+
                               |
                               v
+------------------------------------------------------------------+
|                       SERVICE LAYER (Protocols)                   |
|  +------------------+  +------------------+  +------------------+ |
|  | CompanionService |  | NetworkService   |  | DiscoveryService | |
|  | - Bonjour        |  | - WiFi info      |  | - Local scan     | |
|  | - TCP/JSON       |  | - Path monitor   |  | - Bonjour browse | |
|  +------------------+  +------------------+  +------------------+ |
+------------------------------------------------------------------+
                               |
                               v
+------------------------------------------------------------------+
|                       DATA LAYER (SwiftData)                      |
|  +------------------+  +------------------+  +------------------+ |
|  | LocalDevice      |  | MonitoringTarget |  | AppSettings      | |
|  | @Model           |  | @Model           |  | @AppStorage      | |
|  +------------------+  +------------------+  +------------------+ |
+------------------------------------------------------------------+
```

### 1.2 Dependency Injection

All services use protocol-based DI for testability:

```swift
// Service protocols allow mock injection
protocol CompanionServiceProtocol: Sendable { ... }
protocol NetworkServiceProtocol: Sendable { ... }
protocol DiscoveryServiceProtocol: Sendable { ... }
protocol PingServiceProtocol: Sendable { ... }
```

---

## 2. Data Models (SwiftData)

### 2.1 LocalDevice

Must match macOS LocalDevice for sync compatibility.

```swift
import Foundation
import SwiftData

@Model
final class LocalDevice {
    @Attribute(.unique) var id: UUID

    var name: String
    var hostname: String?
    var ipAddress: String
    var macAddress: String?

    var deviceTypeRaw: String  // Stored as String for SwiftData
    var connectionTypeRaw: String

    var vendor: String?
    var isOnline: Bool
    var lastSeen: Date?
    var firstDiscovered: Date
    var notes: String?
    var isFavorite: Bool
    var openPorts: [Int]?

    // Computed properties for type-safe access
    var deviceType: DeviceType {
        get { DeviceType(rawValue: deviceTypeRaw) ?? .unknown }
        set { deviceTypeRaw = newValue.rawValue }
    }

    var connectionType: ConnectionType {
        get { ConnectionType(rawValue: connectionTypeRaw) ?? .unknown }
        set { connectionTypeRaw = newValue.rawValue }
    }

    var displayName: String {
        if !name.isEmpty { return name }
        if let hostname = hostname, !hostname.isEmpty { return hostname }
        return ipAddress
    }

    init(
        name: String = "",
        hostname: String? = nil,
        ipAddress: String,
        macAddress: String? = nil,
        deviceType: DeviceType = .unknown,
        connectionType: ConnectionType = .unknown,
        vendor: String? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.hostname = hostname
        self.ipAddress = ipAddress
        self.macAddress = macAddress
        self.deviceTypeRaw = deviceType.rawValue
        self.connectionTypeRaw = connectionType.rawValue
        self.vendor = vendor
        self.isOnline = true
        self.lastSeen = Date()
        self.firstDiscovered = Date()
        self.isFavorite = false
    }
}
```

### 2.2 MonitoringTarget

Must match macOS MonitoringTarget for sync compatibility.

```swift
import Foundation
import SwiftData

@Model
final class MonitoringTarget {
    @Attribute(.unique) var id: UUID

    var name: String
    var host: String
    var port: Int?
    var protocolType: String  // Stored as String
    var intervalSeconds: Int
    var isEnabled: Bool
    var status: String  // Stored as String
    var lastChecked: Date?
    var lastResponseTime: Double?
    var notes: String?
    var createdAt: Date
    var modifiedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \TargetStatistics.target)
    var statistics: [TargetStatistics]?

    // Computed properties
    var targetProtocol: TargetProtocol {
        get { TargetProtocol(rawValue: protocolType) ?? .icmp }
        set { protocolType = newValue.rawValue }
    }

    var targetStatus: TargetStatus {
        get { TargetStatus(rawValue: status) ?? .unknown }
        set { status = newValue.rawValue }
    }

    init(
        name: String,
        host: String,
        port: Int? = nil,
        protocolType: TargetProtocol = .icmp,
        intervalSeconds: Int = 60,
        isEnabled: Bool = true,
        notes: String? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.host = host
        self.port = port
        self.protocolType = protocolType.rawValue
        self.intervalSeconds = intervalSeconds
        self.isEnabled = isEnabled
        self.status = TargetStatus.unknown.rawValue
        self.notes = notes
        self.createdAt = Date()
        self.modifiedAt = Date()
    }
}
```

### 2.3 TargetStatistics

```swift
import Foundation
import SwiftData

@Model
final class TargetStatistics {
    @Attribute(.unique) var id: UUID

    var periodStart: Date
    var periodEnd: Date
    var periodTypeRaw: String
    var totalChecks: Int
    var successfulChecks: Int
    var failedChecks: Int
    var averageResponseTime: Double?
    var minResponseTime: Double?
    var maxResponseTime: Double?

    @Relationship var target: MonitoringTarget?

    var periodType: StatisticsPeriodType {
        get { StatisticsPeriodType(rawValue: periodTypeRaw) ?? .hourly }
        set { periodTypeRaw = newValue.rawValue }
    }

    var uptime: Double {
        guard totalChecks > 0 else { return 0 }
        return Double(successfulChecks) / Double(totalChecks)
    }

    init(
        periodStart: Date,
        periodEnd: Date,
        periodType: StatisticsPeriodType = .hourly,
        target: MonitoringTarget? = nil
    ) {
        self.id = UUID()
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.periodTypeRaw = periodType.rawValue
        self.totalChecks = 0
        self.successfulChecks = 0
        self.failedChecks = 0
        self.target = target
    }
}
```

### 2.4 Supporting Enumerations

```swift
// DeviceType.swift
enum DeviceType: String, Codable, CaseIterable, Identifiable {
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
}

// TargetProtocol.swift
enum TargetProtocol: String, Codable, CaseIterable, Identifiable {
    case icmp = "ICMP"
    case tcp = "TCP"
    case udp = "UDP"
    case http = "HTTP"
    case https = "HTTPS"

    var id: String { rawValue }

    var defaultPort: Int? {
        switch self {
        case .icmp: return nil
        case .tcp: return 80
        case .udp: return 53
        case .http: return 80
        case .https: return 443
        }
    }
}

// TargetStatus.swift
enum TargetStatus: String, Codable, CaseIterable, Identifiable {
    case online = "Online"
    case offline = "Offline"
    case degraded = "Degraded"
    case unknown = "Unknown"
    case checking = "Checking"

    var id: String { rawValue }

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
        case .unknown: return .secondary
        case .checking: return .blue
        }
    }
}

// ConnectionType.swift
enum ConnectionType: String, Codable, CaseIterable, Identifiable {
    case ethernet = "Ethernet"
    case wifi = "Wi-Fi"
    case cellular = "Cellular"
    case vpn = "VPN"
    case unknown = "Unknown"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .ethernet: return "cable.connector"
        case .wifi: return "wifi"
        case .cellular: return "antenna.radiowaves.left.and.right"
        case .vpn: return "lock.shield"
        case .unknown: return "questionmark.circle"
        }
    }
}

// StatisticsPeriodType.swift
enum StatisticsPeriodType: String, Codable, CaseIterable {
    case hourly = "Hourly"
    case daily = "Daily"
    case weekly = "Weekly"
    case monthly = "Monthly"
}
```

---

## 3. Companion Service Protocol

### 3.1 Message Types (Must Match macOS)

```swift
// CompanionMessageType.swift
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
```

### 3.2 Message Structure

```swift
// CompanionMessage.swift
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
```

### 3.3 Payload Types

```swift
// HelloPayload.swift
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

// StatusPayload.swift
struct StatusPayload: Codable, Sendable {
    let isMonitoring: Bool
    let sessionDuration: TimeInterval
    let onlineTargets: Int
    let offlineTargets: Int
    let totalDevices: Int
    let lastUpdate: Date
}

// TargetSyncData.swift (matches macOS)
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
}

// DeviceSyncData.swift (matches macOS)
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
}

// StatisticsSyncData.swift (matches macOS)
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

// ErrorPayload.swift
struct ErrorPayload: Codable, Sendable {
    let code: Int
    let message: String
}
```

### 3.4 iOS Companion Client Service

```swift
// CompanionClientService.swift
import Foundation
import Network

protocol CompanionServiceProtocol: Sendable {
    func startDiscovery() async
    func stopDiscovery()
    func connect(to endpoint: NWEndpoint) async throws
    func disconnect()

    var isConnected: Bool { get }
    var connectionState: ConnectionState { get }
    var discoveredMacs: [DiscoveredMac] { get }

    func requestTargets() async throws -> [TargetSyncData]
    func requestDevices() async throws -> [DeviceSyncData]
    func requestStatistics(targetIds: [UUID]?) async throws -> [StatisticsSyncData]
    func requestStatus() async throws -> StatusPayload
    func syncTargets(_ targets: [TargetSyncData]) async throws
    func syncDevices(_ devices: [DeviceSyncData]) async throws
}

enum ConnectionState: Equatable {
    case disconnected
    case discovering
    case connecting
    case connected(macName: String)
    case error(String)
}

struct DiscoveredMac: Identifiable, Hashable {
    let id: UUID
    let name: String
    let endpoint: NWEndpoint
    let txtRecord: NWTXTRecord?
}

@Observable
final class CompanionClientService: CompanionServiceProtocol, @unchecked Sendable {

    static let serviceType = "_netmon._tcp"
    static let servicePort: UInt16 = 8849

    private var browser: NWBrowser?
    private var connection: NWConnection?
    private let queue = DispatchQueue(label: "com.netmon.companion.client", qos: .userInitiated)
    private let lock = NSLock()

    // Published state
    private(set) var isConnected: Bool = false
    private(set) var connectionState: ConnectionState = .disconnected
    private(set) var discoveredMacs: [DiscoveredMac] = []

    // Pending requests
    private var pendingRequests: [String: CheckedContinuation<Data?, Error>] = [:]

    // MARK: - Discovery

    func startDiscovery() async {
        connectionState = .discovering

        let parameters = NWParameters()
        parameters.includePeerToPeer = true

        let browser = NWBrowser(
            for: .bonjour(type: Self.serviceType, domain: nil),
            using: parameters
        )

        browser.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                print("[CompanionClient] Browser ready")
            case .failed(let error):
                print("[CompanionClient] Browser failed: \(error)")
                self?.connectionState = .error(error.localizedDescription)
            default:
                break
            }
        }

        browser.browseResultsChangedHandler = { [weak self] results, changes in
            self?.handleBrowseResults(results)
        }

        browser.start(queue: queue)
        self.browser = browser
    }

    func stopDiscovery() {
        browser?.cancel()
        browser = nil
    }

    private func handleBrowseResults(_ results: Set<NWBrowser.Result>) {
        let macs = results.compactMap { result -> DiscoveredMac? in
            guard case .service(let name, _, _, _) = result.endpoint else {
                return nil
            }
            return DiscoveredMac(
                id: UUID(),
                name: name,
                endpoint: result.endpoint,
                txtRecord: result.metadata.flatMap {
                    if case .bonjour(let record) = $0 { return record }
                    return nil
                }
            )
        }

        DispatchQueue.main.async {
            self.discoveredMacs = macs
        }
    }

    // MARK: - Connection

    func connect(to endpoint: NWEndpoint) async throws {
        connectionState = .connecting

        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = true

        let connection = NWConnection(to: endpoint, using: parameters)

        return try await withCheckedThrowingContinuation { continuation in
            connection.stateUpdateHandler = { [weak self] state in
                switch state {
                case .ready:
                    self?.isConnected = true
                    self?.connectionState = .connected(macName: endpoint.debugDescription)
                    self?.startReceiving()
                    self?.sendHello()
                    continuation.resume()
                case .failed(let error):
                    self?.isConnected = false
                    self?.connectionState = .error(error.localizedDescription)
                    continuation.resume(throwing: error)
                case .cancelled:
                    self?.isConnected = false
                    self?.connectionState = .disconnected
                default:
                    break
                }
            }

            connection.start(queue: queue)
            self.connection = connection
        }
    }

    func disconnect() {
        connection?.cancel()
        connection = nil
        isConnected = false
        connectionState = .disconnected
    }

    // MARK: - Message Handling (4-byte length prefix)

    private func sendMessage(_ message: CompanionMessage) {
        guard let connection = connection,
              let messageData = try? JSONEncoder().encode(message) else {
            return
        }

        // Length prefix (4 bytes, big-endian)
        var length = UInt32(messageData.count).bigEndian
        let lengthData = Data(bytes: &length, count: 4)

        connection.send(content: lengthData + messageData, completion: .contentProcessed { error in
            if let error = error {
                print("[CompanionClient] Send error: \(error)")
            }
        })
    }

    private func startReceiving() {
        receiveNextMessage()
    }

    private func receiveNextMessage() {
        guard let connection = connection else { return }

        // Read 4-byte length prefix
        connection.receive(minimumIncompleteLength: 4, maximumLength: 4) { [weak self] content, _, isComplete, error in
            guard let self = self else { return }

            if isComplete || error != nil {
                self.disconnect()
                return
            }

            guard let lengthData = content, lengthData.count == 4 else {
                self.receiveNextMessage()
                return
            }

            let length = lengthData.withUnsafeBytes { $0.load(as: UInt32.self).bigEndian }

            // Read message body
            connection.receive(minimumIncompleteLength: Int(length), maximumLength: Int(length)) { [weak self] messageData, _, _, error in
                guard let self = self else { return }

                if let messageData = messageData,
                   let message = try? JSONDecoder().decode(CompanionMessage.self, from: messageData) {
                    self.handleMessage(message)
                }

                self.receiveNextMessage()
            }
        }
    }

    private func handleMessage(_ message: CompanionMessage) {
        // Resume pending request if this is a response
        lock.lock()
        if let continuation = pendingRequests.removeValue(forKey: message.id) {
            lock.unlock()
            continuation.resume(returning: message.payload)
            return
        }
        lock.unlock()

        // Handle unsolicited messages
        switch message.type {
        case .hello:
            print("[CompanionClient] Received hello from Mac")
        case .ping:
            sendMessage(CompanionMessage(type: .pong, id: message.id))
        case .goodbye:
            disconnect()
        default:
            break
        }
    }

    private func sendHello() {
        let payload = HelloPayload.iOS
        guard let payloadData = try? JSONEncoder().encode(payload) else { return }
        sendMessage(CompanionMessage(type: .hello, payload: payloadData))
    }

    // MARK: - Request/Response

    private func sendRequest(_ type: CompanionMessageType, payload: Data? = nil) async throws -> Data? {
        let message = CompanionMessage(type: type, payload: payload)

        return try await withCheckedThrowingContinuation { continuation in
            lock.lock()
            pendingRequests[message.id] = continuation
            lock.unlock()

            sendMessage(message)

            // Timeout after 30 seconds
            Task {
                try await Task.sleep(nanoseconds: 30_000_000_000)
                self.lock.lock()
                if let cont = self.pendingRequests.removeValue(forKey: message.id) {
                    self.lock.unlock()
                    cont.resume(throwing: CompanionError.timeout)
                } else {
                    self.lock.unlock()
                }
            }
        }
    }

    // MARK: - API Methods

    func requestTargets() async throws -> [TargetSyncData] {
        guard let data = try await sendRequest(.getTargets) else {
            return []
        }
        return try JSONDecoder().decode([TargetSyncData].self, from: data)
    }

    func requestDevices() async throws -> [DeviceSyncData] {
        guard let data = try await sendRequest(.getDevices) else {
            return []
        }
        return try JSONDecoder().decode([DeviceSyncData].self, from: data)
    }

    func requestStatistics(targetIds: [UUID]? = nil) async throws -> [StatisticsSyncData] {
        var payload: Data? = nil
        if let ids = targetIds {
            payload = try JSONEncoder().encode(ids)
        }
        guard let data = try await sendRequest(.getStatistics, payload: payload) else {
            return []
        }
        return try JSONDecoder().decode([StatisticsSyncData].self, from: data)
    }

    func requestStatus() async throws -> StatusPayload {
        guard let data = try await sendRequest(.getStatus) else {
            throw CompanionError.invalidResponse
        }
        return try JSONDecoder().decode(StatusPayload.self, from: data)
    }

    func syncTargets(_ targets: [TargetSyncData]) async throws {
        let payload = try JSONEncoder().encode(targets)
        _ = try await sendRequest(.syncTargets, payload: payload)
    }

    func syncDevices(_ devices: [DeviceSyncData]) async throws {
        let payload = try JSONEncoder().encode(devices)
        _ = try await sendRequest(.syncDevices, payload: payload)
    }
}

enum CompanionError: Error, LocalizedError {
    case timeout
    case invalidResponse
    case notConnected
    case connectionFailed(String)

    var errorDescription: String? {
        switch self {
        case .timeout: return "Request timed out"
        case .invalidResponse: return "Invalid response from Mac"
        case .notConnected: return "Not connected to Mac"
        case .connectionFailed(let msg): return "Connection failed: \(msg)"
        }
    }
}
```

---

## 4. ViewModels

### 4.1 DashboardViewModel

```swift
import Foundation
import Observation
import SwiftData

@Observable
final class DashboardViewModel {
    // Connection state
    var connectionMode: ConnectionMode = .standalone
    var macConnectionStatus: MacConnectionStatus = .disconnected
    var connectedMacName: String?

    // Network status
    var networkStatus: NetworkStatus?
    var isLoading = false
    var errorMessage: String?

    // Stats
    var onlineTargetsCount: Int = 0
    var offlineTargetsCount: Int = 0
    var totalDevicesCount: Int = 0

    // Session
    var sessionStartTime: Date?
    var sessionDuration: TimeInterval {
        guard let start = sessionStartTime else { return 0 }
        return Date().timeIntervalSince(start)
    }

    private let networkService: NetworkServiceProtocol
    private let companionService: CompanionServiceProtocol

    init(
        networkService: NetworkServiceProtocol = NetworkService(),
        companionService: CompanionServiceProtocol = CompanionClientService()
    ) {
        self.networkService = networkService
        self.companionService = companionService
    }

    func loadDashboard() async {
        isLoading = true
        defer { isLoading = false }

        do {
            networkStatus = try await networkService.getCurrentStatus()

            if companionService.isConnected {
                let status = try await companionService.requestStatus()
                onlineTargetsCount = status.onlineTargets
                offlineTargetsCount = status.offlineTargets
                totalDevicesCount = status.totalDevices
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func connectToMac(_ mac: DiscoveredMac) async {
        macConnectionStatus = .connecting
        do {
            try await companionService.connect(to: mac.endpoint)
            macConnectionStatus = .connected
            connectedMacName = mac.name
            connectionMode = .paired
        } catch {
            macConnectionStatus = .error(error.localizedDescription)
        }
    }

    func disconnectFromMac() {
        companionService.disconnect()
        macConnectionStatus = .disconnected
        connectedMacName = nil
        connectionMode = .standalone
    }
}

enum ConnectionMode: String {
    case standalone = "Standalone"
    case paired = "Paired"
    case remote = "Remote"
}

enum MacConnectionStatus: Equatable {
    case disconnected
    case connecting
    case connected
    case error(String)
}
```

### 4.2 MapViewModel

```swift
import Foundation
import Observation

@Observable
final class MapViewModel {
    var devices: [LocalDevice] = []
    var gatewayDevice: LocalDevice?
    var isLoading = false
    var errorMessage: String?

    // Layout state
    var centerPoint: CGPoint = .zero
    var zoomLevel: Double = 1.0

    private let discoveryService: DiscoveryServiceProtocol
    private let companionService: CompanionServiceProtocol

    init(
        discoveryService: DiscoveryServiceProtocol = DiscoveryService(),
        companionService: CompanionServiceProtocol = CompanionClientService()
    ) {
        self.discoveryService = discoveryService
        self.companionService = companionService
    }

    func loadDevices() async {
        isLoading = true
        defer { isLoading = false }

        do {
            if companionService.isConnected {
                // Load from Mac
                let syncData = try await companionService.requestDevices()
                devices = syncData.map { data in
                    let device = LocalDevice(
                        name: data.name,
                        hostname: data.hostname,
                        ipAddress: data.ipAddress,
                        macAddress: data.macAddress,
                        deviceType: DeviceType(rawValue: data.deviceType) ?? .unknown,
                        vendor: data.vendor
                    )
                    device.isOnline = data.isOnline
                    device.lastSeen = data.lastSeen
                    device.notes = data.notes
                    return device
                }
            }

            // Identify gateway
            gatewayDevice = devices.first { $0.deviceType == .router }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func calculateLayout(in size: CGSize) -> [DevicePosition] {
        guard !devices.isEmpty else { return [] }

        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = min(size.width, size.height) / 3

        var positions: [DevicePosition] = []

        // Gateway at center
        if let gateway = gatewayDevice {
            positions.append(DevicePosition(device: gateway, position: center))
        }

        // Other devices in a circle
        let otherDevices = devices.filter { $0.id != gatewayDevice?.id }
        for (index, device) in otherDevices.enumerated() {
            let angle = (2 * .pi / Double(otherDevices.count)) * Double(index) - .pi / 2
            let x = center.x + radius * cos(angle)
            let y = center.y + radius * sin(angle)
            positions.append(DevicePosition(device: device, position: CGPoint(x: x, y: y)))
        }

        return positions
    }
}

struct DevicePosition: Identifiable {
    let id: UUID
    let device: LocalDevice
    let position: CGPoint

    init(device: LocalDevice, position: CGPoint) {
        self.id = device.id
        self.device = device
        self.position = position
    }
}
```

---

## 5. UI Components

### 5.1 GlassCard Component

```swift
import SwiftUI

struct GlassCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding()
            .glassEffect()  // iOS 26 Liquid Glass
            .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

// Fallback for pre-iOS 26
extension View {
    @ViewBuilder
    func glassEffectFallback() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect()
        } else {
            self.background(.ultraThinMaterial)
        }
    }
}
```

### 5.2 StatusIndicator Component

```swift
import SwiftUI

struct StatusIndicator: View {
    let status: TargetStatus
    let size: CGFloat

    init(status: TargetStatus, size: CGFloat = 12) {
        self.status = status
        self.size = size
    }

    var body: some View {
        Circle()
            .fill(status.color)
            .frame(width: size, height: size)
            .overlay {
                if status == .checking {
                    Circle()
                        .stroke(status.color.opacity(0.5), lineWidth: 2)
                        .scaleEffect(1.5)
                        .opacity(0.5)
                }
            }
            .accessibilityLabel(status.rawValue)
    }
}
```

---

## 6. Navigation

### 6.1 App Routes

```swift
import Foundation

enum AppRoute: Hashable {
    case deviceDetail(LocalDevice)
    case targetDetail(MonitoringTarget)
    case toolRunner(ToolType)
    case settings
}

enum ToolType: String, CaseIterable, Identifiable {
    case ping = "Ping"
    case traceroute = "Traceroute"
    case dnsLookup = "DNS Lookup"
    case portScanner = "Port Scanner"
    case bonjourBrowser = "Bonjour Browser"
    case speedTest = "Speed Test"
    case whois = "WHOIS"
    case wakeOnLan = "Wake on LAN"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .ping: return "network"
        case .traceroute: return "point.topleft.down.to.point.bottomright.curvepath"
        case .dnsLookup: return "magnifyingglass"
        case .portScanner: return "door.left.hand.open"
        case .bonjourBrowser: return "bonjour"
        case .speedTest: return "speedometer"
        case .whois: return "info.circle"
        case .wakeOnLan: return "power"
        }
    }
}
```

### 6.2 ContentView (Root Navigation)

```swift
import SwiftUI

struct ContentView: View {
    @State private var selectedTab: Tab = .dashboard
    @State private var navigationPath = NavigationPath()
    @State private var showSettings = false

    var body: some View {
        NavigationStack(path: $navigationPath) {
            TabView(selection: $selectedTab) {
                DashboardView()
                    .tabItem {
                        Label("Dashboard", systemImage: "gauge.medium")
                    }
                    .tag(Tab.dashboard)

                NetworkMapView()
                    .tabItem {
                        Label("Map", systemImage: "network")
                    }
                    .tag(Tab.map)

                ToolsView()
                    .tabItem {
                        Label("Tools", systemImage: "wrench.and.screwdriver")
                    }
                    .tag(Tab.tools)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gear")
                    }
                    .accessibilityIdentifier("app_button_settings")
                }
            }
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .deviceDetail(let device):
                    DeviceDetailView(device: device)
                case .targetDetail(let target):
                    TargetDetailView(target: target)
                case .toolRunner(let tool):
                    ToolRunnerView(tool: tool)
                case .settings:
                    SettingsView()
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
        .accessibilityIdentifier("app_navigationstack")
    }
}

enum Tab: String {
    case dashboard
    case map
    case tools
}
```

---

## 7. Network Services

### 7.1 NetworkService Protocol

```swift
import Foundation
import Network

protocol NetworkServiceProtocol: Sendable {
    func getCurrentStatus() async throws -> NetworkStatus
    func getWiFiInfo() async throws -> WiFiInfo?
    func getGatewayLatency() async throws -> Double?
    func getPublicIP() async throws -> String?
}

struct NetworkStatus: Sendable {
    let connectionType: ConnectionType
    let isConnected: Bool
    let ssid: String?
    let signalStrength: Int?
    let gatewayIP: String?
    let publicIP: String?
    let localIP: String?
    let updatedAt: Date
}

struct WiFiInfo: Sendable {
    let ssid: String
    let bssid: String?
    let signalStrength: Int?
    let channel: Int?
    let securityType: String?
}
```

---

## 8. Test Strategy

### 8.1 Unit Tests

```swift
// ModelTests.swift
import Testing
@testable import NetMonCompanion

@Test func localDevice_init_setsDefaultValues() {
    let device = LocalDevice(ipAddress: "192.168.1.100")

    #expect(device.ipAddress == "192.168.1.100")
    #expect(device.name.isEmpty)
    #expect(device.deviceType == .unknown)
    #expect(device.isOnline == true)
}

@Test func monitoringTarget_init_setsDefaultProtocol() {
    let target = MonitoringTarget(name: "Test", host: "8.8.8.8")

    #expect(target.targetProtocol == .icmp)
    #expect(target.intervalSeconds == 60)
    #expect(target.isEnabled == true)
}

// ViewModelTests.swift
@Test func dashboardViewModel_loadDashboard_updatesStatus() async {
    let mockNetwork = MockNetworkService()
    let mockCompanion = MockCompanionService()
    let viewModel = DashboardViewModel(
        networkService: mockNetwork,
        companionService: mockCompanion
    )

    await viewModel.loadDashboard()

    #expect(viewModel.networkStatus != nil)
    #expect(viewModel.isLoading == false)
}
```

### 8.2 Integration Tests

```swift
// CompanionServiceTests.swift
@Test func companionMessage_encodeDecode_roundTrips() throws {
    let original = CompanionMessage(type: .getTargets, payload: nil)

    let data = try JSONEncoder().encode(original)
    let decoded = try JSONDecoder().decode(CompanionMessage.self, from: data)

    #expect(decoded.type == original.type)
    #expect(decoded.id == original.id)
}
```

---

## 9. Accessibility Identifiers

### 9.1 Dashboard Screen

| Element | Identifier |
|---------|------------|
| Session Card | `dashboard_card_session` |
| WiFi Card | `dashboard_card_wifi` |
| Gateway Card | `dashboard_card_gateway` |
| ISP Card | `dashboard_card_isp` |
| Targets Card | `dashboard_card_targets` |
| Devices Card | `dashboard_card_devices` |
| Refresh Button | `dashboard_button_refresh` |
| Connection Status | `dashboard_label_connectionStatus` |

### 9.2 Map Screen

| Element | Identifier |
|---------|------------|
| Map Canvas | `map_canvas` |
| Device Node | `map_node_device_{id}` |
| Gateway Node | `map_node_gateway` |
| Zoom In | `map_button_zoomIn` |
| Zoom Out | `map_button_zoomOut` |

### 9.3 Tools Screen

| Element | Identifier |
|---------|------------|
| Tools Grid | `tools_grid` |
| Tool Card | `tools_card_{toolType}` |
| Ping Host Field | `ping_textfield_host` |
| Ping Start Button | `ping_button_start` |
| Ping Results List | `ping_list_results` |

### 9.4 Settings Screen

| Element | Identifier |
|---------|------------|
| Settings List | `settings_list` |
| Connection Section | `settings_section_connection` |
| Auto-Connect Toggle | `settings_toggle_autoConnect` |
| Theme Picker | `settings_picker_theme` |
| Clear Data Button | `settings_button_clearData` |

---

## 10. File Structure

```
NetMonCompanion/
├── NetMonCompanionApp.swift       # @main entry point
├── ContentView.swift               # Root navigation
│
├── Models/
│   ├── LocalDevice.swift           # @Model
│   ├── MonitoringTarget.swift      # @Model
│   ├── TargetStatistics.swift      # @Model
│   ├── DeviceType.swift            # Enum
│   ├── TargetProtocol.swift        # Enum
│   ├── TargetStatus.swift          # Enum
│   ├── ConnectionType.swift        # Enum
│   └── StatisticsPeriodType.swift  # Enum
│
├── ViewModels/
│   ├── DashboardViewModel.swift
│   ├── MapViewModel.swift
│   ├── ToolsViewModel.swift
│   ├── DevicesViewModel.swift
│   └── SettingsViewModel.swift
│
├── Views/
│   ├── Dashboard/
│   │   ├── DashboardView.swift
│   │   ├── SessionCard.swift
│   │   ├── WiFiCard.swift
│   │   ├── GatewayCard.swift
│   │   ├── ISPCard.swift
│   │   ├── TargetsSummaryCard.swift
│   │   └── DevicesSummaryCard.swift
│   │
│   ├── Map/
│   │   ├── NetworkMapView.swift
│   │   ├── DeviceNodeView.swift
│   │   └── ConnectionLineView.swift
│   │
│   ├── Tools/
│   │   ├── ToolsView.swift
│   │   ├── ToolRunnerView.swift
│   │   ├── PingToolView.swift
│   │   ├── TracerouteToolView.swift
│   │   ├── DNSLookupToolView.swift
│   │   ├── PortScannerToolView.swift
│   │   ├── BonjourBrowserView.swift
│   │   ├── SpeedTestView.swift
│   │   ├── WHOISToolView.swift
│   │   └── WakeOnLANToolView.swift
│   │
│   ├── Settings/
│   │   ├── SettingsView.swift
│   │   ├── ConnectionSettingsView.swift
│   │   ├── MonitoringSettingsView.swift
│   │   ├── AppearanceSettingsView.swift
│   │   └── DataPrivacyView.swift
│   │
│   └── Components/
│       ├── GlassCard.swift
│       ├── StatusIndicator.swift
│       ├── SignalStrengthView.swift
│       └── LoadingView.swift
│
├── Services/
│   ├── CompanionClientService.swift
│   ├── NetworkService.swift
│   ├── DiscoveryService.swift
│   └── PingService.swift
│
├── Utilities/
│   ├── Extensions/
│   │   ├── Date+Extensions.swift
│   │   └── String+Extensions.swift
│   └── Helpers/
│       └── IPAddressHelper.swift
│
├── Resources/
│   ├── Assets.xcassets
│   └── Localizable.strings
│
└── NetMonCompanionWidgets/         # Widget Extension
    ├── SmallWidget.swift
    ├── MediumWidget.swift
    └── LargeWidget.swift
```

---

## GATE 1 CHECKLIST - DESIGN REVIEW

### Technical Design
- [x] System architecture documented (MVVM + Services)
- [x] Component responsibilities defined
- [x] Data flow documented
- [x] Protocol compatibility with macOS verified

### Data Modeling
- [x] Data models defined with all properties
- [x] Relationships documented
- [x] Persistence strategy defined (SwiftData)
- [x] Sync data structures match macOS

### UI/UX Design
- [x] All screens/views identified
- [x] Navigation flow documented
- [x] State management approach defined (@Observable)
- [x] Component descriptions provided

### Implementation Planning
- [x] Implementation broken into TDD cycles (37 cycles across 8 phases)
- [x] Each cycle has clear deliverable
- [x] Cycle sequence respects dependencies

### Test Strategy
- [x] Test types identified (unit, integration, UI)
- [x] Coverage target: 80%+
- [x] Mock strategy defined (protocol-based)
- [x] Testing framework: Swift Testing

### Accessibility
- [x] Identifier naming convention defined
- [x] All screens have identifier mappings
- [x] Supports Appium-XCUITest automation

**GATE 1 STATUS: PASSED - Ready for Implementation Phase**
