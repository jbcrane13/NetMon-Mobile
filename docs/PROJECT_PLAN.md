# Project Plan: NetMon Companion for iOS

## Overview

**Project:** NetMon Companion for iOS
**Platform:** iOS 26+ (required for Liquid Glass APIs)
**Created:** 2024-11-27
**Status:** Plan Phase Complete - Ready for Design Phase

---

## Project Description

A mobile companion app for NetMon macOS that provides:
1. Remote network monitoring via Bonjour sync with Mac app
2. On-device network diagnostics from iOS device's perspective
3. Local device scanning capabilities
4. iOS 26 Liquid Glass design showcase

---

## Compatibility with macOS NetMon App

### Communication Protocol
| Property | Value |
|----------|-------|
| Service Type | `_netmon._tcp` |
| Port | 8849 |
| Protocol | TCP with custom message framing |
| Message Format | 4-byte big-endian length prefix + JSON payload |

### Message Types
```
hello           - Connection handshake
goodbye         - Disconnection
ping/pong       - Keep-alive
getTargets      - Request monitoring targets
targets         - Send targets data
getDevices      - Request local devices
devices         - Send devices data
getStatistics   - Request statistics
statistics      - Send statistics data
getStatus       - Request app status
status          - Send status payload
syncTargets     - Sync targets from iOS
syncDevices     - Sync device metadata from iOS
syncAck         - Acknowledge sync
error           - Error response
```

### Data Sync Behavior
- Targets: Full CRUD sync (bidirectional)
- Devices: Only `name` and `notes` sync TO Mac
- Statistics: Last 7 days, read-only from Mac

---

## Requirements Summary

### Confirmed Requirements

| ID | Requirement | Priority | Status |
|----|-------------|----------|--------|
| R1 | Dashboard with Liquid Glass cards | High | Confirmed |
| R2 | Mac companion pairing via Bonjour | High | Confirmed |
| R3 | Network Map with radial topology | High | Confirmed |
| R4 | Network tools suite (8 tools) | Medium | Confirmed |
| R5 | Local device discovery | Medium | Confirmed |
| R6 | Settings management | Medium | Confirmed |
| R7 | Home screen widgets | Low | Confirmed |
| R8 | Standalone mode diagnostics | Medium | Confirmed |

### Success Criteria

- [ ] App launch: < 1 second to interactive
- [ ] Dashboard load: < 0.5 seconds
- [ ] Network scan: < 20 seconds for /24 subnet
- [ ] Memory usage: < 100MB typical
- [ ] Battery: < 2% per hour monitoring
- [ ] Smooth 60fps glass animations
- [ ] All interactive elements have accessibility identifiers
- [ ] 80%+ test coverage

---

## Scope

### In Scope (MVP)

1. **Dashboard**
   - Session info card (connection mode, timer)
   - WiFi connection card (SSID, signal, channel)
   - Gateway card (IP, latency)
   - ISP card (public IP, ISP name)
   - Targets summary card
   - Devices summary card

2. **Network Map**
   - Radial topology visualization
   - Gateway at center
   - Device nodes with status colors
   - Animated connection lines
   - Device detail sheets

3. **Network Tools**
   - Ping
   - Traceroute
   - DNS Lookup
   - Port Scanner
   - Bonjour Discovery
   - Speed Test
   - WHOIS Lookup
   - Wake on LAN

4. **Mac Companion Communication**
   - Bonjour service discovery
   - TCP connection with JSON protocol
   - Data synchronization
   - Real-time status updates

5. **Settings**
   - Connection settings
   - Monitoring settings
   - Notification preferences
   - Appearance (theme, accent color)
   - Data & Privacy

6. **Widgets**
   - Small: Network status, WiFi name
   - Medium: WiFi info, gateway latency, target count
   - Large: Full summary with target list

### Out of Scope

- CloudKit remote sync (post-MVP)
- Apple Watch companion app
- Background monitoring beyond BGTaskScheduler
- Advanced network topology mapping
- VPN detection/management
- Historical data beyond synced statistics

### Future Phases (Post-MVP)

- CloudKit sync for remote access
- Apple Watch glances
- Advanced analytics and reporting
- Custom alert rules
- Siri shortcuts integration

---

## Architecture Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| State Management | @Observable | iOS 17+ standard, cleaner than ObservableObject |
| Persistence | SwiftData | iOS 17+ standard, simpler than Core Data |
| Navigation | NavigationStack | Type-safe routing with NavigationPath |
| UI Framework | SwiftUI + Liquid Glass | iOS 26 design showcase |
| Networking | Network.framework | Native Bonjour and TCP support |
| Concurrency | async/await | Modern Swift concurrency |
| DI Pattern | Protocol-based | Testability, modularity |

---

## Data Models

### SwiftData Models

**LocalDevice (@Model)**
```
@Attribute(.unique) id: UUID
name: String
hostname: String?
ipAddress: String
macAddress: String
deviceType: DeviceType
connectionType: ConnectionType
vendor: String?
isOnline: Bool
lastSeen: Date
firstDiscovered: Date
notes: String?
isFavorite: Bool
openPorts: [Int]?
```

**MonitoringTarget (@Model)**
```
@Attribute(.unique) id: UUID
name: String
host: String
port: Int?
protocolType: TargetProtocol
intervalSeconds: Int
isEnabled: Bool
status: TargetStatus
lastChecked: Date?
lastResponseTime: Double?
notes: String?
createdAt: Date
modifiedAt: Date

@Relationship(deleteRule: .cascade) statistics: [TargetStatistics]?
@Relationship(deleteRule: .cascade) sessions: [MonitoringSession]?
```

### Enumerations

**DeviceType**
```
computer, laptop, phone, tablet, router, printer,
server, iot, smartTV, gameConsole, networkStorage, unknown
```

**TargetProtocol**
```
icmp, tcp, udp, http, https
```

**TargetStatus**
```
online, offline, degraded, unknown, checking
```

**ConnectionType**
```
ethernet, wifi, cellular, vpn, unknown
```

### Sync Data Structures

**TargetSyncData (Codable)** - Mirrors MonitoringTarget for JSON
**DeviceSyncData (Codable)** - Mirrors LocalDevice for JSON
**StatisticsSyncData (Codable)** - Aggregated statistics
**CompanionMessage (Codable)** - type + payload + timestamp

---

## Screens & Navigation

### Tab Bar Structure
```
+--------------------------------------------------+
|                    TabView                        |
+--------------------------------------------------+
|  [Dashboard]    [Map]    [Tools]     [Settings]  |
+--------------------------------------------------+
```

### Navigation Flow
```
+-------------------------------------------------------------+
|                     NavigationStack                          |
+-------------------------------------------------------------+
|                                                             |
|  TabView                                                    |
|  +-------------------------------------------------------+  |
|  |                                                       |  |
|  |  Dashboard Tab                                        |  |
|  |  +-------------------------------------------+        |  |
|  |  | GlassEffectContainer                      |        |  |
|  |  |  +----------+ +----------+ +----------+   |        |  |
|  |  |  | Session  | | WiFi     | | Gateway  |   |        |  |
|  |  |  | Card     | | Card     | | Card     |   |        |  |
|  |  |  +----------+ +----------+ +----------+   |        |  |
|  |  |  +----------+ +----------+ +----------+   |        |  |
|  |  |  | ISP      | | Targets  | | Devices  |   |        |  |
|  |  |  | Card     | | Card     | | Card     |   |        |  |
|  |  |  +----------+ +----------+ +----------+   |        |  |
|  |  +-------------------------------------------+        |  |
|  |                                                       |  |
|  |  Map Tab --> NetworkMapView --> DeviceDetailSheet     |  |
|  |                                                       |  |
|  |  Tools Tab --> ToolsGridView --> [ToolView]           |  |
|  |                                                       |  |
|  +-------------------------------------------------------+  |
|                                                             |
|  Settings (gear icon) --> SettingsView                      |
|                                                             |
+-------------------------------------------------------------+
```

---

## Implementation Phases

### Phase 1: Foundation & Project Setup (4 Cycles)

**Cycle 1.1: Xcode Project Creation**
- Create iOS app project (iOS 26.0+, SwiftUI, SwiftData)
- Configure folder structure
- Set up entitlements (Local Network, Location)
- Configure Info.plist permissions

**Cycle 1.2: SwiftData Models**
- LocalDevice model
- MonitoringTarget model
- MonitoringSession model
- TargetStatistics model
- Supporting enums

**Cycle 1.3: Service Protocols**
- NetworkServiceProtocol
- DiscoveryServiceProtocol
- CompanionServiceProtocol
- PingServiceProtocol

**Cycle 1.4: Navigation Shell**
- TabView with 3 tabs
- NavigationStack with AppRoute enum
- Settings gear icon navigation
- GlassEffectContainer setup

---

### Phase 2: Companion Service (4 Cycles)

**Cycle 2.1: Bonjour Service Discovery**
- NWBrowser for `_netmon._tcp`
- Service resolution
- Connection state management

**Cycle 2.2: Message Protocol**
- CompanionMessage struct
- 4-byte length-prefixed framing
- JSON encoding/decoding
- All message types

**Cycle 2.3: Connection Management**
- NWConnection establishment
- Reconnection logic
- Keep-alive ping/pong
- Error handling

**Cycle 2.4: Data Sync Operations**
- getTargets/targets flow
- getDevices/devices flow
- getStatistics/statistics flow
- syncTargets/syncDevices

---

### Phase 3: Dashboard Feature (6 Cycles)

**Cycle 3.1: GlassCard Component**
- Reusable glass card (.glassEffect())
- GlassEffectContainer
- Coordinated transitions (.glassEffectID())

**Cycle 3.2: Session Info Card**
- Connection mode indicator
- Session duration timer
- Mac connection status

**Cycle 3.3: WiFi Connection Card**
- SSID display
- Signal strength indicator
- Channel information

**Cycle 3.4: Gateway Card**
- Gateway IP address
- Latency display
- Connection quality

**Cycle 3.5: ISP Card**
- Public IP address
- ISP name lookup
- Connection type

**Cycle 3.6: Quick Stats Cards**
- Targets summary
- Devices summary
- Pull-to-refresh

---

### Phase 4: Network Map (3 Cycles)

**Cycle 4.1: Radial Layout Engine**
- Gateway at center
- Device positioning algorithm
- Animation system

**Cycle 4.2: Device Node View**
- Device type icons
- Status color coding
- Tap interaction

**Cycle 4.3: Map Integration**
- Canvas rendering
- Zoom/pan gestures
- Real-time updates

---

### Phase 5: Network Tools (8 Cycles)

**Cycle 5.1: Tools Grid UI**
**Cycle 5.2: Ping Tool**
**Cycle 5.3: Traceroute Tool**
**Cycle 5.4: DNS Lookup Tool**
**Cycle 5.5: Port Scanner Tool**
**Cycle 5.6: Bonjour Discovery Tool**
**Cycle 5.7: Speed Test Tool**
**Cycle 5.8: WHOIS & Wake on LAN**

---

### Phase 6: Device Discovery (4 Cycles)

**Cycle 6.1: Discovery Service**
**Cycle 6.2: Device List View**
**Cycle 6.3: Device Detail View**
**Cycle 6.4: Vendor Lookup**

---

### Phase 7: Settings (5 Cycles)

**Cycle 7.1: Settings Navigation**
**Cycle 7.2: Connection Settings**
**Cycle 7.3: Monitoring Settings**
**Cycle 7.4: Appearance Settings**
**Cycle 7.5: Data & Privacy**

---

### Phase 8: Widgets (3 Cycles)

**Cycle 8.1: Small Widget**
**Cycle 8.2: Medium Widget**
**Cycle 8.3: Large Widget**

---

## Test Strategy

### Unit Tests (Swift Testing)
- Model tests (initialization, computed properties)
- ViewModel tests (state management, async operations)
- Service tests with mocks
- Message encoding/decoding tests

### Integration Tests
- SwiftData persistence (CRUD operations)
- Companion service connection flow
- Network service integration

### UI Tests (XCUITest)
- Navigation flows
- Tab switching
- Tool execution
- Settings modification

**Coverage Target: 80%+**

---

## Accessibility Requirements

All interactive elements MUST have accessibility identifiers.

### Naming Convention
```
<screen>_<element-type>_<purpose>
```

### Examples
```swift
// Buttons
.accessibilityIdentifier("dashboard_button_refresh")

// Cards
.accessibilityIdentifier("dashboard_card_wifi")

// List items with dynamic ID
.accessibilityIdentifier("deviceList_cell_device_\(device.id)")

// Text fields
.accessibilityIdentifier("tools_textfield_pingHost")
```

### Requirements
- [ ] All buttons have accessibilityIdentifier
- [ ] All cards have accessibilityIdentifier
- [ ] All list items have unique identifiers with item ID
- [ ] All text fields have accessibilityIdentifier and accessibilityLabel
- [ ] Decorative images use accessibilityHidden(true)
- [ ] VoiceOver labels for all interactive elements

---

## Risks and Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| iOS 26 Liquid Glass APIs not yet available | High | Conditional compilation with fallback to standard materials |
| Local network permission rejection | Medium | Clear permission prompts, graceful degradation to standalone |
| Limited ARP access on iOS | Medium | Rely on Bonjour discovery and Mac sync |
| Background execution limits | Low | Use BGTaskScheduler appropriately |
| Mac not discoverable on network | Medium | Manual IP entry option, clear troubleshooting guidance |

---

## Permissions Required

### Info.plist Keys
```xml
NSLocalNetworkUsageDescription - Device discovery and Mac connection
NSLocationWhenInUseUsageDescription - WiFi SSID access
NSBonjourServices - _netmon._tcp
UIBackgroundModes - fetch, processing
```

### Entitlements
```xml
com.apple.developer.networking.multicast - Bonjour browsing
```

---

## GATE 0 CHECKLIST - PLAN REVIEW

### Requirements Clarity
- [x] All requirements documented from PRD
- [x] macOS compatibility requirements identified
- [x] Success criteria defined and measurable

### Scope Definition
- [x] In-scope items explicitly listed
- [x] Out-of-scope items explicitly listed
- [x] MVP vs future phases clearly delineated
- [x] Dependencies identified

### Decision Documentation
- [x] zen:planner used for project breakdown
- [x] Architecture decisions documented
- [x] Protocol compatibility verified with macOS app

### Sign-off
- [x] Plan documented
- [ ] User confirmation for Design phase

**GATE 0 STATUS: PASSED - Ready for Design Phase**
