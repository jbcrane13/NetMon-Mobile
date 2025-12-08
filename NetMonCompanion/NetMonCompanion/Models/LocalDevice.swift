//
//  LocalDevice.swift
//  NetMonCompanion
//
//  SwiftData model for discovered local network devices
//  Must match macOS NetMon LocalDevice structure for sync compatibility
//

import Foundation
import SwiftData

/// A discovered device on the local network
@Model
final class LocalDevice {
    /// Unique identifier
    @Attribute(.unique) var id: UUID

    /// Display name (user-assigned or auto-detected)
    var name: String

    /// Hostname (if resolvable)
    var hostname: String?

    /// IP address
    var ipAddress: String

    /// MAC address (if available)
    var macAddress: String?

    /// Device type classification (stored as raw value for SwiftData)
    var deviceTypeRaw: String

    /// Connection type (stored as raw value for SwiftData)
    var connectionTypeRaw: String

    /// Vendor/manufacturer (derived from MAC OUI)
    var vendor: String?

    /// Whether the device is currently online
    var isOnline: Bool

    /// Last time the device was seen
    var lastSeen: Date?

    /// First time the device was discovered
    var firstDiscovered: Date

    /// User notes
    var notes: String?

    /// Whether this device is marked as favorite
    var isFavorite: Bool

    /// Open ports discovered
    var openPorts: [Int]?

    // MARK: - Computed Properties

    var deviceType: DeviceType {
        get { DeviceType(rawValue: deviceTypeRaw) ?? .unknown }
        set { deviceTypeRaw = newValue.rawValue }
    }

    var connectionType: ConnectionType {
        get { ConnectionType(rawValue: connectionTypeRaw) ?? .unknown }
        set { connectionTypeRaw = newValue.rawValue }
    }

    /// Returns the best available display name
    var displayName: String {
        if !name.isEmpty {
            return name
        }
        if let hostname = hostname, !hostname.isEmpty {
            return hostname
        }
        return ipAddress
    }

    /// Returns a formatted MAC address (AA:BB:CC:DD:EE:FF)
    var formattedMacAddress: String? {
        guard let mac = macAddress else { return nil }
        // Ensure consistent formatting
        let cleaned = mac.replacingOccurrences(of: ":", with: "")
            .replacingOccurrences(of: "-", with: "")
            .uppercased()
        guard cleaned.count == 12 else { return mac }

        var formatted = ""
        for (index, char) in cleaned.enumerated() {
            if index > 0 && index % 2 == 0 {
                formatted += ":"
            }
            formatted.append(char)
        }
        return formatted
    }

    // MARK: - Initialization

    init(
        id: UUID = UUID(),
        name: String = "",
        hostname: String? = nil,
        ipAddress: String,
        macAddress: String? = nil,
        deviceType: DeviceType = .unknown,
        connectionType: ConnectionType = .unknown,
        vendor: String? = nil
    ) {
        self.id = id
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

// MARK: - Hashable Conformance

extension LocalDevice: Hashable {
    static func == (lhs: LocalDevice, rhs: LocalDevice) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - Sample Data

extension LocalDevice {
    static var sampleDevices: [LocalDevice] {
        [
            {
                let device = LocalDevice(
                    name: "MacBook Pro",
                    hostname: "macbook-pro.local",
                    ipAddress: "192.168.1.100",
                    macAddress: "AA:BB:CC:DD:EE:FF",
                    deviceType: .laptop,
                    connectionType: .wifi,
                    vendor: "Apple Inc."
                )
                device.isFavorite = true
                return device
            }(),
            LocalDevice(
                name: "Router",
                hostname: "router.local",
                ipAddress: "192.168.1.1",
                macAddress: "11:22:33:44:55:66",
                deviceType: .router,
                connectionType: .ethernet,
                vendor: "ASUS"
            ),
            LocalDevice(
                name: "",
                hostname: nil,
                ipAddress: "192.168.1.150",
                macAddress: "99:88:77:66:55:44",
                deviceType: .unknown,
                connectionType: .wifi
            ),
            LocalDevice(
                name: "iPhone",
                hostname: "iphone.local",
                ipAddress: "192.168.1.101",
                macAddress: "AA:11:BB:22:CC:33",
                deviceType: .phone,
                connectionType: .wifi,
                vendor: "Apple Inc."
            ),
            LocalDevice(
                name: "Smart TV",
                hostname: "tv.local",
                ipAddress: "192.168.1.200",
                macAddress: "DD:EE:FF:11:22:33",
                deviceType: .smartTV,
                connectionType: .wifi,
                vendor: "Samsung"
            )
        ]
    }
}
