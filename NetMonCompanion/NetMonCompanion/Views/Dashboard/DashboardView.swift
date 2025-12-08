//
//  DashboardView.swift
//  NetMonCompanion
//
//  Main dashboard view with network status cards
//

import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var targets: [MonitoringTarget]
    @Query private var devices: [LocalDevice]

    @State private var isRefreshing = false

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // Connection Status Card
                ConnectionStatusCard()
                    .accessibilityIdentifier("dashboard_card_connection")

                // WiFi Card
                WiFiStatusCard()
                    .accessibilityIdentifier("dashboard_card_wifi")

                // Gateway Card
                GatewayCard()
                    .accessibilityIdentifier("dashboard_card_gateway")

                // ISP Card
                ISPCard()
                    .accessibilityIdentifier("dashboard_card_isp")

                // Targets Summary
                TargetsSummaryCard(targets: targets)
                    .accessibilityIdentifier("dashboard_card_targets")

                // Devices Summary
                DevicesSummaryCard(devices: devices)
                    .accessibilityIdentifier("dashboard_card_devices")
            }
            .padding()
        }
        .navigationTitle("Dashboard")
        .refreshable {
            await refreshDashboard()
        }
        .accessibilityIdentifier("dashboard_scrollview")
    }

    private func refreshDashboard() async {
        isRefreshing = true
        // TODO: Implement refresh logic
        try? await Task.sleep(nanoseconds: 500_000_000)
        isRefreshing = false
    }
}

// MARK: - Placeholder Cards

struct ConnectionStatusCard: View {
    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "link")
                        .font(.title2)
                        .foregroundStyle(.cyan)
                    Text("Connection")
                        .font(.headline)
                    Spacer()
                    Text("Standalone")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Divider()

                HStack {
                    VStack(alignment: .leading) {
                        Text("Mode")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("On-device")
                            .font(.subheadline)
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("Session")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("00:00:00")
                            .font(.subheadline.monospacedDigit())
                    }
                }
            }
        }
    }
}

struct WiFiStatusCard: View {
    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "wifi")
                        .font(.title2)
                        .foregroundStyle(.green)
                    Text("WiFi")
                        .font(.headline)
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }

                Divider()

                HStack {
                    VStack(alignment: .leading) {
                        Text("Network")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Loading...")
                            .font(.subheadline)
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("Signal")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("--")
                            .font(.subheadline)
                    }
                }
            }
        }
    }
}

struct GatewayCard: View {
    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "wifi.router")
                        .font(.title2)
                        .foregroundStyle(.blue)
                    Text("Gateway")
                        .font(.headline)
                    Spacer()
                }

                Divider()

                HStack {
                    VStack(alignment: .leading) {
                        Text("IP Address")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Loading...")
                            .font(.subheadline)
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("Latency")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("-- ms")
                            .font(.subheadline.monospacedDigit())
                    }
                }
            }
        }
    }
}

struct ISPCard: View {
    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "globe")
                        .font(.title2)
                        .foregroundStyle(.purple)
                    Text("Internet")
                        .font(.headline)
                    Spacer()
                }

                Divider()

                HStack {
                    VStack(alignment: .leading) {
                        Text("Public IP")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Loading...")
                            .font(.subheadline)
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("ISP")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("--")
                            .font(.subheadline)
                    }
                }
            }
        }
    }
}

struct TargetsSummaryCard: View {
    let targets: [MonitoringTarget]

    private var onlineCount: Int {
        targets.filter { $0.targetStatus == .online }.count
    }

    private var offlineCount: Int {
        targets.filter { $0.targetStatus == .offline }.count
    }

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "target")
                        .font(.title2)
                        .foregroundStyle(.orange)
                    Text("Targets")
                        .font(.headline)
                    Spacer()
                    Text("\(targets.count) total")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Divider()

                HStack {
                    Label("\(onlineCount)", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Spacer()
                    Label("\(offlineCount)", systemImage: "xmark.circle.fill")
                        .foregroundStyle(.red)
                }
                .font(.subheadline)
            }
        }
    }
}

struct DevicesSummaryCard: View {
    let devices: [LocalDevice]

    private var onlineCount: Int {
        devices.filter { $0.isOnline }.count
    }

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "laptopcomputer.and.iphone")
                        .font(.title2)
                        .foregroundStyle(.indigo)
                    Text("Devices")
                        .font(.headline)
                    Spacer()
                    Text("\(devices.count) total")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Divider()

                HStack {
                    Label("\(onlineCount) online", systemImage: "circle.fill")
                        .foregroundStyle(.green)
                    Spacer()
                }
                .font(.subheadline)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        DashboardView()
    }
    .modelContainer(for: [LocalDevice.self, MonitoringTarget.self], inMemory: true)
}
