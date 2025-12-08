//
//  NetworkService.swift
//  NetMonCompanion
//

import Foundation
import Network

final class NetworkService: NetworkServiceProtocol, @unchecked Sendable {
    private let monitor: NWPathMonitor
    private let monitorQueue: DispatchQueue
    private var currentPath: NWPath?

    private(set) var pathStatus: NWPath.Status = .unsatisfied
    private(set) var isConnected: Bool = false

    init() {
        self.monitor = NWPathMonitor()
        self.monitorQueue = DispatchQueue(label: "com.netmon.networkmonitor", qos: .utility)
    }

    deinit { stopMonitoring() }

    func getCurrentStatus() async throws -> NetworkStatus {
        let path = currentPath ?? monitor.currentPath
        let connectionType = determineConnectionType(from: path)
        let connected = path.status == .satisfied
        let wifiInfo = try? await getWiFiInfo()
        let gateway = getGatewayIP()
        let local = getLocalIP()
        let publicIP = try? await getPublicIP()

        return NetworkStatus(
            connectionType: connectionType, isConnected: connected,
            ssid: wifiInfo?.ssid, signalStrength: wifiInfo?.signalStrength,
            gatewayIP: gateway, publicIP: publicIP, localIP: local,
            dnsServers: nil, updatedAt: Date()
        )
    }

    func getWiFiInfo() async throws -> WiFiInfo? {
        guard let path = currentPath ?? Optional(monitor.currentPath),
              path.usesInterfaceType(.wifi) else { return nil }
        return WiFiInfo(ssid: "Connected WiFi", bssid: nil, signalStrength: nil,
                        channel: nil, securityType: nil, noiseLevel: nil)
    }

    func getGatewayLatency() async throws -> Double? {
        guard let gateway = getGatewayIP() else { return nil }
        let startTime = CFAbsoluteTimeGetCurrent()
        let endpoint = NWEndpoint.hostPort(host: NWEndpoint.Host(gateway), port: 80)
        let connection = NWConnection(to: endpoint, using: .tcp)

        return try await withCheckedThrowingContinuation { continuation in
            var completed = false
            connection.stateUpdateHandler = { state in
                guard !completed else { return }
                switch state {
                case .ready:
                    completed = true
                    let latency = (CFAbsoluteTimeGetCurrent() - startTime) * 1000
                    connection.cancel()
                    continuation.resume(returning: latency)
                case .failed(let error):
                    completed = true
                    connection.cancel()
                    continuation.resume(throwing: error)
                case .cancelled:
                    if !completed { completed = true; continuation.resume(returning: nil) }
                default: break
                }
            }
            connection.start(queue: monitorQueue)
            DispatchQueue.global().asyncAfter(deadline: .now() + 5) {
                guard !completed else { return }
                completed = true
                connection.cancel()
                continuation.resume(returning: nil)
            }
        }
    }

    func getPublicIP() async throws -> String? {
        let url = URL(string: "https://api.ipify.org")!
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else { return nil }
        return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func getLocalIP() -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }
        for ifptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
            let interface = ifptr.pointee
            let addrFamily = interface.ifa_addr.pointee.sa_family
            if addrFamily == UInt8(AF_INET) {
                let name = String(cString: interface.ifa_name)
                if name == "en0" || name == "pdp_ip0" {
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    getnameinfo(interface.ifa_addr, socklen_t(interface.ifa_addr.pointee.sa_len),
                                &hostname, socklen_t(hostname.count), nil, 0, NI_NUMERICHOST)
                    address = String(cString: hostname)
                    if name == "en0" { break }
                }
            }
        }
        return address
    }

    func getGatewayIP() -> String? {
        if let localIP = getLocalIP() {
            let components = localIP.split(separator: ".")
            if components.count == 4 {
                return "\(components[0]).\(components[1]).\(components[2]).1"
            }
        }
        return nil
    }

    func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            self?.currentPath = path
            self?.pathStatus = path.status
            self?.isConnected = path.status == .satisfied
        }
        monitor.start(queue: monitorQueue)
    }

    func stopMonitoring() { monitor.cancel() }

    private func determineConnectionType(from path: NWPath) -> ConnectionType {
        if path.usesInterfaceType(.wifi) { return .wifi }
        else if path.usesInterfaceType(.cellular) { return .cellular }
        else if path.usesInterfaceType(.wiredEthernet) { return .ethernet }
        else { return .unknown }
    }
}
