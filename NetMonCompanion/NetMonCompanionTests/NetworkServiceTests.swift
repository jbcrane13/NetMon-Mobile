//
//  NetworkServiceTests.swift
//  NetMonCompanionTests
//

import Testing
@testable import NetMonCompanion

@Suite("NetworkService Tests")
struct NetworkServiceTests {

    @Test("Service initializes correctly")
    func initialization() {
        let service = NetworkService()
        #expect(service.isConnected == false)
    }

    @Test("Local IP format is valid")
    func localIPFormat() {
        let service = NetworkService()
        if let ip = service.getLocalIP() {
            let components = ip.split(separator: ".")
            #expect(components.count == 4)
            for component in components {
                let value = Int(component)
                #expect(value != nil)
                #expect(value! >= 0 && value! <= 255)
            }
        }
    }

    @Test("Gateway IP derived from local IP")
    func gatewayIPDerivation() {
        let service = NetworkService()
        if let localIP = service.getLocalIP(), let gatewayIP = service.getGatewayIP() {
            let localComponents = localIP.split(separator: ".")
            let gatewayComponents = gatewayIP.split(separator: ".")

            #expect(localComponents[0] == gatewayComponents[0])
            #expect(localComponents[1] == gatewayComponents[1])
            #expect(localComponents[2] == gatewayComponents[2])
            #expect(gatewayComponents[3] == "1")
        }
    }
}
