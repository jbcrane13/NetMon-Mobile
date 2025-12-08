//
//  DashboardViewModel.swift
//  NetMonCompanion
//

import Foundation
import SwiftData

@Observable
final class DashboardViewModel {
    // MARK: - Services
    private let networkService: NetworkService
    private let companionService: CompanionClientService
    private let discoveryService: NetMonDiscoveryService

    // MARK: - State
    var networkStatus: NetworkStatus?
    var isConnectedToMac: Bool { companionService.connectionState.isConnected }
    var connectedMacName: String? {
        if case .connected(let macName) = companionService.connectionState {
            return macName
        }
        return nil
    }
    var discoveredMacs: [DiscoveredMac] = []
    var isDiscovering: Bool = false
    var isLoading: Bool = false
    var errorMessage: String?

    // MARK: - Data
    var targets: [MonitoringTarget] = []
    var devices: [LocalDevice] = []

    // MARK: - Computed
    var onlineTargets: Int { targets.filter { $0.status == "online" }.count }
    var offlineTargets: Int { targets.filter { $0.status == "offline" }.count }
    var totalDevices: Int { devices.count }

    // MARK: - Initialization
    init(networkService: NetworkService = NetworkService(),
         companionService: CompanionClientService = CompanionClientService(),
         discoveryService: NetMonDiscoveryService = NetMonDiscoveryService()) {
        self.networkService = networkService
        self.companionService = companionService
        self.discoveryService = discoveryService
    }

    // MARK: - Actions
    @MainActor
    func refresh() async {
        isLoading = true
        errorMessage = nil

        do {
            networkStatus = try await networkService.getCurrentStatus()
        } catch {
            errorMessage = "Failed to get network status: \(error.localizedDescription)"
        }

        isLoading = false
    }

    @MainActor
    func startMacDiscovery() async {
        isDiscovering = true
        discoveredMacs = []

        do {
            for try await mac in discoveryService.discoverMacs(timeout: 10) {
                if !discoveredMacs.contains(where: { $0.id == mac.id }) {
                    discoveredMacs.append(mac)
                }
            }
        } catch {
            errorMessage = "Discovery failed: \(error.localizedDescription)"
        }

        isDiscovering = false
    }

    @MainActor
    func connectToMac(_ mac: DiscoveredMac) async {
        isLoading = true
        errorMessage = nil

        do {
            try await companionService.connect(to: mac.endpoint)
            await syncFromMac()
        } catch {
            errorMessage = "Connection failed: \(error.localizedDescription)"
        }

        isLoading = false
    }

    func disconnectFromMac() {
        companionService.disconnect()
    }

    @MainActor
    func syncFromMac() async {
        guard isConnectedToMac else { return }

        do {
            let targetData = try await companionService.requestTargets()
            targets = targetData.map { $0.toModel() }

            let deviceData = try await companionService.requestDevices()
            devices = deviceData.map { $0.toModel() }
        } catch {
            errorMessage = "Sync failed: \(error.localizedDescription)"
        }
    }
}
