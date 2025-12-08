//
//  ContentView.swift
//  NetMonCompanion
//
//  Root navigation with TabView and NavigationStack
//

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
                    .accessibilityIdentifier("tab_dashboard")

                NetworkMapView()
                    .tabItem {
                        Label("Map", systemImage: "network")
                    }
                    .tag(Tab.map)
                    .accessibilityIdentifier("tab_map")

                ToolsView()
                    .tabItem {
                        Label("Tools", systemImage: "wrench.and.screwdriver")
                    }
                    .tag(Tab.tools)
                    .accessibilityIdentifier("tab_tools")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gear")
                    }
                    .accessibilityIdentifier("app_button_settings")
                    .accessibilityLabel("Settings")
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
                NavigationStack {
                    SettingsView()
                }
            }
        }
        .accessibilityIdentifier("app_navigationstack")
    }
}

// MARK: - Tab Enum

enum Tab: String, CaseIterable {
    case dashboard
    case map
    case tools
}

// MARK: - App Routes

enum AppRoute: Hashable {
    case deviceDetail(LocalDevice)
    case targetDetail(MonitoringTarget)
    case toolRunner(ToolType)
    case settings

    func hash(into hasher: inout Hasher) {
        switch self {
        case .deviceDetail(let device):
            hasher.combine("deviceDetail")
            hasher.combine(device.id)
        case .targetDetail(let target):
            hasher.combine("targetDetail")
            hasher.combine(target.id)
        case .toolRunner(let tool):
            hasher.combine("toolRunner")
            hasher.combine(tool.rawValue)
        case .settings:
            hasher.combine("settings")
        }
    }

    static func == (lhs: AppRoute, rhs: AppRoute) -> Bool {
        switch (lhs, rhs) {
        case (.deviceDetail(let l), .deviceDetail(let r)):
            return l.id == r.id
        case (.targetDetail(let l), .targetDetail(let r)):
            return l.id == r.id
        case (.toolRunner(let l), .toolRunner(let r)):
            return l == r
        case (.settings, .settings):
            return true
        default:
            return false
        }
    }
}

// MARK: - Tool Type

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

    var description: String {
        switch self {
        case .ping: return "Test connectivity to a host"
        case .traceroute: return "Trace the route to a host"
        case .dnsLookup: return "Look up DNS records"
        case .portScanner: return "Scan for open ports"
        case .bonjourBrowser: return "Browse Bonjour services"
        case .speedTest: return "Test network speed"
        case .whois: return "Look up domain information"
        case .wakeOnLan: return "Wake a device remotely"
        }
    }
}

// MARK: - Preview

#Preview {
    ContentView()
        .modelContainer(for: [LocalDevice.self, MonitoringTarget.self], inMemory: true)
}
