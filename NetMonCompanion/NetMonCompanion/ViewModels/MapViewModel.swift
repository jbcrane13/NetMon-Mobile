//
//  MapViewModel.swift
//  NetMonCompanion
//

import Foundation
import SwiftUI

@Observable
final class MapViewModel {
    // MARK: - State
    var devices: [LocalDevice] = []
    var selectedDevice: LocalDevice?
    var isLoading: Bool = false
    var errorMessage: String?

    // MARK: - Layout
    var centerPoint: CGPoint = .zero
    var radius: CGFloat = 120

    // MARK: - Computed
    var gatewayDevice: LocalDevice? {
        devices.first { $0.deviceType == .router }
    }

    var nonGatewayDevices: [LocalDevice] {
        devices.filter { $0.deviceType != .router }
    }

    // MARK: - Layout Calculation
    func position(for device: LocalDevice, at index: Int, total: Int, in size: CGSize) -> CGPoint {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)

        if device.deviceType == .router {
            return center
        }

        let angleStep = (2.0 * Double.pi) / Double(max(total - 1, 1))
        let angle = angleStep * Double(index) - Double.pi / 2.0

        return CGPoint(
            x: center.x + Foundation.cos(angle) * Double(radius),
            y: center.y + Foundation.sin(angle) * Double(radius)
        )
    }

    func deviceColor(for device: LocalDevice) -> Color {
        switch device.connectionType {
        case .wifi: return .blue
        case .ethernet: return .green
        case .cellular: return .orange
        case .vpn: return .purple
        case .unknown: return .gray
        }
    }

    func deviceIcon(for device: LocalDevice) -> String {
        device.deviceType.icon
    }

    // MARK: - Actions
    func selectDevice(_ device: LocalDevice?) {
        selectedDevice = device
    }

    @MainActor
    func refreshDevices(from modelContext: Any) async {
        // Fetch devices from SwiftData context
        isLoading = true
        // Implementation would fetch from modelContext
        isLoading = false
    }
}
