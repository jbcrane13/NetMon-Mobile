//
//  NetworkMapView.swift
//  NetMonCompanion
//
//  Visual radial network topology map
//

import SwiftUI
import SwiftData

struct NetworkMapView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var devices: [LocalDevice]

    @State private var selectedDevice: LocalDevice?
    @State private var scale: CGFloat = 1.0

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background gradient
                RadialGradient(
                    colors: [
                        Color.blue.opacity(0.1),
                        Color.clear
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: geometry.size.width / 2
                )

                // Network map canvas
                Canvas { context, size in
                    drawConnectionLines(context: context, size: size)
                }

                // Device nodes
                ForEach(devicePositions(in: geometry.size)) { position in
                    DeviceNodeView(device: position.device)
                        .position(position.point)
                        .scaleEffect(scale)
                        .onTapGesture {
                            selectedDevice = position.device
                        }
                        .accessibilityIdentifier("map_node_device_\(position.device.id)")
                }

                // Center gateway indicator
                if let gateway = gatewayDevice {
                    GatewayNodeView(device: gateway)
                        .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                        .scaleEffect(scale)
                        .onTapGesture {
                            selectedDevice = gateway
                        }
                        .accessibilityIdentifier("map_node_gateway")
                }
            }
            .gesture(
                MagnificationGesture()
                    .onChanged { value in
                        scale = max(0.5, min(2.0, value))
                    }
            )
        }
        .navigationTitle("Network Map")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    // TODO: Refresh map
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .accessibilityIdentifier("map_button_refresh")
            }
        }
        .sheet(item: $selectedDevice) { device in
            DeviceDetailSheet(device: device)
        }
        .accessibilityIdentifier("map_canvas")
    }

    // MARK: - Computed Properties

    private var gatewayDevice: LocalDevice? {
        devices.first { $0.deviceType == .router }
    }

    private var otherDevices: [LocalDevice] {
        devices.filter { $0.deviceType != .router }
    }

    // MARK: - Layout

    private func devicePositions(in size: CGSize) -> [DevicePosition] {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = min(size.width, size.height) / 3

        return otherDevices.enumerated().map { index, device in
            let angle = (2 * .pi / Double(max(1, otherDevices.count))) * Double(index) - .pi / 2
            let x = center.x + radius * cos(angle)
            let y = center.y + radius * sin(angle)
            return DevicePosition(device: device, point: CGPoint(x: x, y: y))
        }
    }

    private func drawConnectionLines(context: GraphicsContext, size: CGSize) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)

        for position in devicePositions(in: size) {
            var path = Path()
            path.move(to: center)
            path.addLine(to: position.point)

            let color = position.device.isOnline ? Color.green : Color.gray
            context.stroke(path, with: .color(color.opacity(0.5)), lineWidth: 2)
        }
    }
}

// MARK: - Device Position

struct DevicePosition: Identifiable {
    let id: UUID
    let device: LocalDevice
    let point: CGPoint

    init(device: LocalDevice, point: CGPoint) {
        self.id = device.id
        self.device = device
        self.point = point
    }
}

// MARK: - Device Node View

struct DeviceNodeView: View {
    let device: LocalDevice

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(device.isOnline ? Color.green.opacity(0.2) : Color.gray.opacity(0.2))
                    .frame(width: 50, height: 50)

                Image(systemName: device.deviceType.icon)
                    .font(.title2)
                    .foregroundStyle(device.isOnline ? .green : .gray)
            }

            Text(device.displayName)
                .font(.caption2)
                .lineLimit(1)
                .frame(maxWidth: 60)
        }
    }
}

// MARK: - Gateway Node View

struct GatewayNodeView: View {
    let device: LocalDevice

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.3))
                    .frame(width: 70, height: 70)

                Circle()
                    .stroke(Color.blue, lineWidth: 3)
                    .frame(width: 70, height: 70)

                Image(systemName: "wifi.router")
                    .font(.title)
                    .foregroundStyle(.blue)
            }

            Text(device.displayName)
                .font(.caption)
                .fontWeight(.medium)
        }
    }
}

// MARK: - Device Detail Sheet

struct DeviceDetailSheet: View {
    let device: LocalDevice
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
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
                }
            }
            .navigationTitle(device.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .accessibilityIdentifier("deviceDetail_button_done")
                }
            }
        }
        .accessibilityIdentifier("deviceDetail_sheet")
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        NetworkMapView()
    }
    .modelContainer(for: LocalDevice.self, inMemory: true)
}
