//
//  CompanionMessageTests.swift
//  NetMonCompanionTests
//

import Testing
import Foundation
@testable import NetMonCompanion

@Suite("CompanionMessage Tests")
struct CompanionMessageTests {

    @Test("Message encoding and decoding")
    func messageRoundTrip() throws {
        let original = CompanionMessage(type: .hello, id: "test-123")

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(original)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(CompanionMessage.self, from: data)

        #expect(decoded.type == original.type)
        #expect(decoded.id == original.id)
    }

    @Test("Message type raw values match protocol")
    func messageTypeRawValues() {
        #expect(CompanionMessageType.hello.rawValue == "hello")
        #expect(CompanionMessageType.goodbye.rawValue == "goodbye")
        #expect(CompanionMessageType.ping.rawValue == "ping")
        #expect(CompanionMessageType.pong.rawValue == "pong")
        #expect(CompanionMessageType.getTargets.rawValue == "get_targets")
        #expect(CompanionMessageType.targets.rawValue == "targets")
        #expect(CompanionMessageType.getDevices.rawValue == "get_devices")
        #expect(CompanionMessageType.devices.rawValue == "devices")
        #expect(CompanionMessageType.syncAck.rawValue == "sync_ack")
    }

    @Test("HelloPayload encoding")
    func helloPayloadEncoding() throws {
        let payload = HelloPayload(
            appName: "NetMon Companion",
            appVersion: "1.0",
            platform: "iOS",
            deviceName: "Test iPhone",
            capabilities: ["targets", "devices", "statistics"]
        )

        let data = try JSONEncoder().encode(payload)
        let decoded = try JSONDecoder().decode(HelloPayload.self, from: data)

        #expect(decoded.appName == payload.appName)
        #expect(decoded.deviceName == payload.deviceName)
        #expect(decoded.platform == payload.platform)
        #expect(decoded.appVersion == payload.appVersion)
    }

    @Test("StatusPayload encoding")
    func statusPayloadEncoding() throws {
        let status = StatusPayload(
            isMonitoring: true,
            sessionDuration: 3600.0,
            onlineTargets: 5,
            offlineTargets: 2,
            totalDevices: 10,
            lastUpdate: Date()
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(status)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(StatusPayload.self, from: data)

        #expect(decoded.isMonitoring == status.isMonitoring)
        #expect(decoded.onlineTargets == status.onlineTargets)
        #expect(decoded.offlineTargets == status.offlineTargets)
        #expect(decoded.totalDevices == status.totalDevices)
    }

    @Test("ErrorPayload encoding")
    func errorPayloadEncoding() throws {
        let error = ErrorPayload(code: 404, message: "Not found")

        let data = try JSONEncoder().encode(error)
        let decoded = try JSONDecoder().decode(ErrorPayload.self, from: data)

        #expect(decoded.code == error.code)
        #expect(decoded.message == error.message)
    }
}
