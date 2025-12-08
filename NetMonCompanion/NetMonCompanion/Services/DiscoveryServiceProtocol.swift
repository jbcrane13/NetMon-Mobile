//
//  DiscoveryServiceProtocol.swift
//  NetMonCompanion
//
//  Protocol for local network device discovery
//

import Foundation

// MARK: - Protocol Definition

/// Protocol for local network device discovery
protocol DiscoveryServiceProtocol: Sendable {
    /// Discover devices on the local network
    func discoverDevices() async throws -> [LocalDevice]

    /// Discover devices with progress updates
    func discoverDevicesWithProgress(onProgress: @escaping @Sendable (DiscoveryProgress) -> Void) async throws -> [LocalDevice]

    /// Discover Bonjour services of a specific type
    func discoverBonjourServices(type: String) async throws -> [BonjourService]

    /// Resolve hostname for an IP address
    func resolveHostname(for ipAddress: String) async throws -> String?

    /// Get MAC address for an IP address (if available)
    func getMacAddress(for ipAddress: String) async throws -> String?

    /// Look up vendor from MAC address OUI
    func lookupVendor(macAddress: String) -> String?

    /// Cancel ongoing discovery
    func cancelDiscovery()

    /// Whether discovery is currently running
    var isDiscovering: Bool { get }
}

// MARK: - Discovery Progress

/// Progress information for device discovery
struct DiscoveryProgress: Sendable {
    let phase: DiscoveryPhase
    let current: Int
    let total: Int
    let message: String

    var percentage: Double {
        guard total > 0 else { return 0 }
        return Double(current) / Double(total)
    }
}

/// Phases of device discovery
enum DiscoveryPhase: String, Sendable {
    case scanning = "Scanning"
    case resolving = "Resolving"
    case identifying = "Identifying"
    case complete = "Complete"
}

// MARK: - Bonjour Service

/// A discovered Bonjour service
struct BonjourService: Identifiable, Sendable {
    let id: UUID
    let name: String
    let type: String
    let domain: String
    let hostName: String?
    let port: Int?
    let txtRecord: [String: String]?

    init(
        id: UUID = UUID(),
        name: String,
        type: String,
        domain: String = "local.",
        hostName: String? = nil,
        port: Int? = nil,
        txtRecord: [String: String]? = nil
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.domain = domain
        self.hostName = hostName
        self.port = port
        self.txtRecord = txtRecord
    }

    /// Full service type string
    var fullType: String {
        "\(type).\(domain)"
    }
}

// MARK: - Common Bonjour Service Types

/// Common Bonjour service types for discovery
enum BonjourServiceType: String, CaseIterable, Identifiable {
    case http = "_http._tcp"
    case https = "_https._tcp"
    case ssh = "_ssh._tcp"
    case sftp = "_sftp-ssh._tcp"
    case smb = "_smb._tcp"
    case afp = "_afp._tcp"
    case ftp = "_ftp._tcp"
    case nfs = "_nfs._tcp"
    case printer = "_printer._tcp"
    case ipp = "_ipp._tcp"
    case airplay = "_airplay._tcp"
    case raop = "_raop._tcp"
    case homekit = "_hap._tcp"
    case homeAssistant = "_home-assistant._tcp"
    case googlecast = "_googlecast._tcp"
    case spotify = "_spotify-connect._tcp"
    case sonos = "_sonos._tcp"
    case plex = "_plex._tcp"
    case daap = "_daap._tcp"
    case airport = "_airport._tcp"
    case timeMachine = "_adisk._tcp"
    case vnc = "_rfb._tcp"
    case rdp = "_rdp._tcp"
    case mqtt = "_mqtt._tcp"
    case netmon = "_netmon._tcp"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .http: return "HTTP Web"
        case .https: return "HTTPS Web"
        case .ssh: return "SSH"
        case .sftp: return "SFTP"
        case .smb: return "SMB File Sharing"
        case .afp: return "AFP File Sharing"
        case .ftp: return "FTP"
        case .nfs: return "NFS"
        case .printer: return "Printer"
        case .ipp: return "IPP Printer"
        case .airplay: return "AirPlay"
        case .raop: return "AirPlay Audio"
        case .homekit: return "HomeKit"
        case .homeAssistant: return "Home Assistant"
        case .googlecast: return "Google Cast"
        case .spotify: return "Spotify Connect"
        case .sonos: return "Sonos"
        case .plex: return "Plex Media Server"
        case .daap: return "iTunes/DAAP"
        case .airport: return "AirPort"
        case .timeMachine: return "Time Machine"
        case .vnc: return "VNC Remote Desktop"
        case .rdp: return "Remote Desktop"
        case .mqtt: return "MQTT"
        case .netmon: return "NetMon"
        }
    }

    var icon: String {
        switch self {
        case .http, .https: return "globe"
        case .ssh, .sftp: return "terminal"
        case .smb, .afp, .ftp, .nfs: return "folder"
        case .printer, .ipp: return "printer"
        case .airplay, .raop: return "airplayvideo"
        case .homekit, .homeAssistant: return "house"
        case .googlecast: return "tv"
        case .spotify: return "music.note"
        case .sonos: return "hifispeaker"
        case .plex: return "play.rectangle"
        case .daap: return "music.note.list"
        case .airport: return "wifi.router"
        case .timeMachine: return "clock.arrow.circlepath"
        case .vnc, .rdp: return "display"
        case .mqtt: return "antenna.radiowaves.left.and.right"
        case .netmon: return "network"
        }
    }
}
