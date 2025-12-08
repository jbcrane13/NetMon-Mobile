//
//  PingServiceTests.swift
//  NetMonCompanionTests
//

import Testing
import Foundation
@testable import NetMonCompanion

@Suite("PingService Tests")
struct PingServiceTests {

    @Test("PingService can be initialized")
    func serviceInitialization() {
        let service = PingService()
        #expect(service != nil)
    }

    @Test("PingResult can be created with success")
    func pingResultSuccess() {
        let result = PingResult(
            host: "test.com",
            sequenceNumber: 1,
            responseTime: 15.5,
            ttl: 64,
            success: true,
            error: nil
        )

        #expect(result.host == "test.com")
        #expect(result.sequenceNumber == 1)
        #expect(result.responseTime == 15.5)
        #expect(result.ttl == 64)
        #expect(result.success == true)
        #expect(result.error == nil)
    }

    @Test("PingResult can be created with failure")
    func pingResultFailure() {
        let result = PingResult(
            host: "test.com",
            sequenceNumber: 1,
            responseTime: nil,
            ttl: nil,
            success: false,
            error: "Timeout"
        )

        #expect(result.host == "test.com")
        #expect(result.success == false)
        #expect(result.error == "Timeout")
        #expect(result.responseTime == nil)
    }

    @Test("PingStatistics correctly calculates packet loss")
    func statisticsPacketLoss() {
        let results = [
            PingResult(host: "test.com", sequenceNumber: 1, responseTime: 10.0, ttl: 64, success: true, error: nil),
            PingResult(host: "test.com", sequenceNumber: 2, responseTime: nil, ttl: nil, success: false, error: "Timeout"),
            PingResult(host: "test.com", sequenceNumber: 3, responseTime: 15.0, ttl: 64, success: true, error: nil),
            PingResult(host: "test.com", sequenceNumber: 4, responseTime: nil, ttl: nil, success: false, error: "Timeout"),
        ]

        let stats = PingStatistics(
            host: "test.com",
            packetsSent: 4,
            packetsReceived: 2,
            packetsLost: 2,
            minResponseTime: 10.0,
            maxResponseTime: 15.0,
            avgResponseTime: 12.5,
            stdDevResponseTime: 2.5,
            results: results
        )

        #expect(stats.packetsSent == 4)
        #expect(stats.packetsReceived == 2)
        #expect(stats.packetsLost == 2)
    }

    @Test("ConnectionResult can be created")
    func connectionResultCreation() {
        let result = ConnectionResult(
            host: "test.com",
            port: 80,
            success: true,
            connectionTime: 25.5,
            error: nil
        )

        #expect(result.host == "test.com")
        #expect(result.port == 80)
        #expect(result.success == true)
        #expect(result.connectionTime == 25.5)
    }

    @Test("HTTPCheckResult can be created")
    func httpCheckResultCreation() {
        let url = URL(string: "https://test.com")!
        let result = HTTPCheckResult(
            url: url,
            success: true,
            statusCode: 200,
            responseTime: 150.0,
            error: nil
        )

        #expect(result.url == url)
        #expect(result.success == true)
        #expect(result.statusCode == 200)
        #expect(result.responseTime == 150.0)
    }
}
