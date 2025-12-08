//
//  ToolsViewModel.swift
//  NetMonCompanion
//

import Foundation

@Observable
final class ToolsViewModel {
    // MARK: - Services
    private let pingService: PingService
    private let discoveryService: DiscoveryService

    // MARK: - Ping State
    var pingHost: String = ""
    var pingResults: [PingResult] = []
    var pingStatistics: PingStatistics?
    var isPinging: Bool = false

    // MARK: - Port Scan State
    var scanHost: String = ""
    var scanPorts: String = "22,80,443,8080"
    var scanResults: [ConnectionResult] = []
    var isScanning: Bool = false

    // MARK: - Discovery State
    var discoveredServices: [BonjourService] = []
    var discoveryProgress: DiscoveryProgress?
    var isDiscovering: Bool = false

    // MARK: - General
    var errorMessage: String?

    // MARK: - Initialization
    init(pingService: PingService = PingService(),
         discoveryService: DiscoveryService = DiscoveryService()) {
        self.pingService = pingService
        self.discoveryService = discoveryService
    }

    // MARK: - Ping Actions
    @MainActor
    func startPing(count: Int = 10) async {
        guard !pingHost.isEmpty else {
            errorMessage = "Please enter a host"
            return
        }

        isPinging = true
        pingResults = []
        pingStatistics = nil
        errorMessage = nil

        do {
            pingStatistics = try await pingService.pingWithStatistics(host: pingHost, count: count)
            pingResults = pingStatistics?.results ?? []
        } catch {
            errorMessage = "Ping failed: \(error.localizedDescription)"
        }

        isPinging = false
    }

    func stopPing() {
        pingService.cancelAll()
        isPinging = false
    }

    // MARK: - Port Scan Actions
    @MainActor
    func startPortScan() async {
        guard !scanHost.isEmpty else {
            errorMessage = "Please enter a host"
            return
        }

        isScanning = true
        scanResults = []
        errorMessage = nil

        let ports = scanPorts.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }

        for port in ports {
            do {
                let result = try await pingService.checkTCPConnection(host: scanHost, port: port, timeout: 3.0)
                scanResults.append(result)
            } catch {
                scanResults.append(ConnectionResult(
                    host: scanHost,
                    port: port,
                    success: false,
                    connectionTime: nil,
                    error: error.localizedDescription
                ))
            }
        }

        isScanning = false
    }

    // MARK: - Discovery Actions
    @MainActor
    func startBonjourScan() async {
        isDiscovering = true
        discoveredServices = []
        errorMessage = nil

        // Scan common service types
        let serviceTypes = ["_http._tcp", "_https._tcp", "_ssh._tcp", "_smb._tcp", "_afpovertcp._tcp"]

        do {
            for serviceType in serviceTypes {
                let services = try await discoveryService.discoverBonjourServices(type: serviceType)
                for service in services where !discoveredServices.contains(where: { $0.id == service.id }) {
                    discoveredServices.append(service)
                }
            }
        } catch {
            errorMessage = "Discovery failed: \(error.localizedDescription)"
        }

        isDiscovering = false
    }

    func stopDiscovery() {
        discoveryService.cancelDiscovery()
        isDiscovering = false
    }

    // MARK: - HTTP Check
    @MainActor
    func checkHTTP(urlString: String) async -> HTTPCheckResult? {
        guard let url = URL(string: urlString) else {
            errorMessage = "Invalid URL"
            return nil
        }

        do {
            return try await pingService.checkHTTP(url: url, timeout: 10.0)
        } catch {
            errorMessage = "HTTP check failed: \(error.localizedDescription)"
            return nil
        }
    }
}
