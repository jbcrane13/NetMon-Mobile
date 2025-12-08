//
//  SettingsView.swift
//  NetMonCompanion
//
//  App settings and configuration
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @AppStorage("autoConnect") private var autoConnect = true
    @AppStorage("checkInterval") private var checkInterval = 60
    @AppStorage("enableNotifications") private var enableNotifications = true
    @AppStorage("theme") private var theme = "system"

    var body: some View {
        List {
            // Connection Settings
            Section {
                Toggle("Auto-connect to Mac", isOn: $autoConnect)
                    .accessibilityIdentifier("settings_toggle_autoConnect")

                NavigationLink {
                    MacConnectionSettingsView()
                } label: {
                    Label("Mac Connection", systemImage: "desktopcomputer")
                }
                .accessibilityIdentifier("settings_link_macConnection")
            } header: {
                Text("Connection")
            }
            .accessibilityIdentifier("settings_section_connection")

            // Monitoring Settings
            Section {
                Picker("Check Interval", selection: $checkInterval) {
                    Text("30 seconds").tag(30)
                    Text("1 minute").tag(60)
                    Text("2 minutes").tag(120)
                    Text("5 minutes").tag(300)
                }
                .accessibilityIdentifier("settings_picker_interval")

                Toggle("Enable Notifications", isOn: $enableNotifications)
                    .accessibilityIdentifier("settings_toggle_notifications")
            } header: {
                Text("Monitoring")
            }
            .accessibilityIdentifier("settings_section_monitoring")

            // Appearance Settings
            Section {
                Picker("Theme", selection: $theme) {
                    Text("System").tag("system")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                .accessibilityIdentifier("settings_picker_theme")
            } header: {
                Text("Appearance")
            }
            .accessibilityIdentifier("settings_section_appearance")

            // Data & Privacy
            Section {
                NavigationLink {
                    DataPrivacyView()
                } label: {
                    Label("Data & Privacy", systemImage: "hand.raised")
                }
                .accessibilityIdentifier("settings_link_privacy")

                Button(role: .destructive) {
                    // TODO: Clear data
                } label: {
                    Label("Clear Local Data", systemImage: "trash")
                }
                .accessibilityIdentifier("settings_button_clearData")
            } header: {
                Text("Data")
            }
            .accessibilityIdentifier("settings_section_data")

            // About
            Section {
                LabeledContent("Version", value: appVersion)
                    .accessibilityIdentifier("settings_label_version")

                LabeledContent("Build", value: buildNumber)
                    .accessibilityIdentifier("settings_label_build")

                Link(destination: URL(string: "https://github.com")!) {
                    Label("View on GitHub", systemImage: "link")
                }
                .accessibilityIdentifier("settings_link_github")
            } header: {
                Text("About")
            }
            .accessibilityIdentifier("settings_section_about")
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") {
                    dismiss()
                }
                .accessibilityIdentifier("settings_button_done")
            }
        }
        .accessibilityIdentifier("settings_list")
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}

// MARK: - Mac Connection Settings

struct MacConnectionSettingsView: View {
    @State private var discoveredMacs: [String] = ["MacBook Pro", "iMac"]
    @State private var selectedMac: String?

    var body: some View {
        List {
            Section {
                ForEach(discoveredMacs, id: \.self) { mac in
                    HStack {
                        Image(systemName: "desktopcomputer")
                        Text(mac)
                        Spacer()
                        if selectedMac == mac {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.blue)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        selectedMac = mac
                    }
                }
            } header: {
                Text("Available Macs")
            } footer: {
                Text("Macs running NetMon on your local network will appear here.")
            }

            Section {
                TextField("Manual IP Address", text: .constant(""))
                    .keyboardType(.numbersAndPunctuation)

                Button("Connect") {
                    // TODO: Connect to IP
                }
            } header: {
                Text("Manual Connection")
            }
        }
        .navigationTitle("Mac Connection")
    }
}

// MARK: - Data & Privacy View

struct DataPrivacyView: View {
    var body: some View {
        List {
            Section {
                Text("NetMon Companion collects network data only from your device and connected Mac. No data is sent to external servers unless you enable CloudKit sync.")
            } header: {
                Text("Data Collection")
            }

            Section {
                Text("All network data is stored locally on your device using SwiftData. You can clear all data at any time from Settings.")
            } header: {
                Text("Data Storage")
            }

            Section {
                LabeledContent("Local Network", value: "Required")
                LabeledContent("Location", value: "WiFi SSID only")
                LabeledContent("Notifications", value: "Optional")
            } header: {
                Text("Permissions Used")
            }
        }
        .navigationTitle("Data & Privacy")
    }
}

// MARK: - Device Detail View (for navigation)

struct DeviceDetailView: View {
    let device: LocalDevice

    var body: some View {
        List {
            Section("Device Info") {
                LabeledContent("Name", value: device.displayName)
                LabeledContent("IP Address", value: device.ipAddress)
                if let mac = device.formattedMacAddress {
                    LabeledContent("MAC Address", value: mac)
                }
                if let vendor = device.vendor {
                    LabeledContent("Vendor", value: vendor)
                }
                LabeledContent("Type", value: device.deviceType.displayName)
            }

            Section("Status") {
                LabeledContent("Online", value: device.isOnline ? "Yes" : "No")
                if let lastSeen = device.lastSeen {
                    LabeledContent("Last Seen", value: lastSeen.formatted())
                }
                LabeledContent("First Discovered", value: device.firstDiscovered.formatted())
            }

            if let ports = device.openPorts, !ports.isEmpty {
                Section("Open Ports") {
                    ForEach(ports, id: \.self) { port in
                        Text("Port \(port)")
                    }
                }
            }
        }
        .navigationTitle(device.displayName)
    }
}

// MARK: - Target Detail View (for navigation)

struct TargetDetailView: View {
    let target: MonitoringTarget

    var body: some View {
        List {
            Section("Target Info") {
                LabeledContent("Name", value: target.name)
                LabeledContent("Host", value: target.hostDisplay)
                LabeledContent("Protocol", value: target.targetProtocol.displayName)
                LabeledContent("Interval", value: "\(target.intervalSeconds)s")
            }

            Section("Status") {
                HStack {
                    Text("Status")
                    Spacer()
                    Image(systemName: target.targetStatus.icon)
                        .foregroundStyle(target.targetStatus.color)
                    Text(target.targetStatus.displayName)
                }

                if let time = target.formattedResponseTime {
                    LabeledContent("Response Time", value: time)
                }

                if let checked = target.lastChecked {
                    LabeledContent("Last Checked", value: checked.formatted())
                }
            }

            Section {
                Toggle("Enabled", isOn: .constant(target.isEnabled))
            }
        }
        .navigationTitle(target.name)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        SettingsView()
    }
}
