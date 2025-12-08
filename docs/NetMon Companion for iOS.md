# NetMon Companion for iOS
### Product Requirements Document
*Version 2.0 - Updated for iOS 26 Liquid Glass & Modern SwiftUI*
## 1. Project Overview
### 1.1 Product Name
NetMon Companion for iOS
### 1.2 Description
A mobile companion app for NetMon macOS that provides remote network monitoring, on-device network diagnostics, and local device scanning capabilities. The app displays data synced from the macOS app while also performing independent network analysis from the iOS device's perspective. This application serves as a showcase of iOS 26 Liquid Glass design language and modern SwiftUI best practices.
### 1.3 Target Platform
* **iOS 26.0 and later** (required for Liquid Glass APIs)
* **iPadOS 26.0 and later**
* Native SwiftUI application (pure SwiftUI, no UIKit unless necessary)
* Optimized for iPhone (primary) and iPad
* Designed as an iOS 26 Liquid Glass design showcase

⠀1.4 Target Users
* NetMon macOS users wanting mobile access
* IT professionals monitoring networks remotely
* Users performing on-device network diagnostics
* SwiftUI developers seeking iOS 26 reference implementations

⠀1.5 Design Language
**iOS 26 Liquid Glass** - Apple's new design paradigm introduced at WWDC 2025. Liquid Glass creates translucent, depth-aware surfaces that reflect and refract their surroundings while dynamically transforming to bring focus to content.
* Depth-aware glass materials using .glassEffect() modifier
* Coordinated glass transitions with .glassEffectID()
* Glass containers for unified visual hierarchy
* Fluid, physics-based animations
* Vibrant blur effects integrated with system appearance

⠀2. Technical Requirements
### 2.1 Frameworks & Technologies
**Core Frameworks**
* **UI Framework:** SwiftUI with iOS 26 Liquid Glass APIs
* **Networking:** Network.framework, NWPathMonitor
* **Local Discovery:** Bonjour/mDNS via Network.framework
* **Companion Communication:** Bonjour local network + CloudKit
* **Data Persistence:** SwiftData with @Model and @Query macros
* **Background Tasks:** BGTaskScheduler for periodic checks
* **Widgets:** WidgetKit for home screen widgets
* **Charts:** Swift Charts framework
* **Concurrency:** Swift Concurrency (async/await, actors)

⠀**State Management (Modern Observation)**
**CRITICAL:** This project uses the modern Observation framework. Do NOT use legacy ObservableObject or Combine for state management.
* **@Observable macro:** Use for all view models and observable state
* **@State:** Use for view-local state AND for owning @Observable objects
* **@Bindable:** Use for two-way bindings to @Observable properties
* **@Environment:** Use with type parameter for DI (replaces @EnvironmentObject)

⠀**Deprecated Patterns (DO NOT USE)**
* ~~ObservableObject protocol~~ → Use @Observable macro
* ~~@Published property wrapper~~ → Not needed with @Observable
* ~~@StateObject~~ → Use @State with @Observable types
* ~~@ObservedObject~~ → Use plain property or @Bindable
* ~~@EnvironmentObject~~ → Use @Environment(TypeName.self)
* ~~Combine for UI state~~ → Use async/await and AsyncSequence

⠀2.2 Architecture Pattern
**Modern MVVM with @Observable**
This project implements modernized MVVM architecture leveraging Swift's Observation framework for clean, efficient state management.
**Architecture Layers**
* **View Layer:** Pure SwiftUI views with Liquid Glass styling
* **ViewModel Layer:** @Observable classes with presentation logic
* **Service Layer:** Protocol-based services for networking and system APIs
* **Model Layer:** SwiftData @Model classes and value types

⠀**ViewModel Pattern Example**
@Observable
final class DashboardViewModel {
    // State - no @Published needed
    var networkStatus: NetworkStatus?
    var isLoading = false
    var errorMessage: String?
    
    private let networkService: NetworkServiceProtocol
    
    func loadStatus() async {
        isLoading = true
        defer { isLoading = false }
        networkStatus = try? await networkService.fetchStatus()
    }
}
### 2.3 Navigation Architecture
Use NavigationStack with type-safe routing for programmatic navigation.
**Navigation Pattern**
enum AppRoute: Hashable {
    case deviceDetail(LocalDevice)
    case toolRunner(ToolType)
    case settings
}

struct ContentView: View {
    @State private var path = NavigationPath()
    
    var body: some View {
        NavigationStack(path: $path) {
            TabView { ... }
            .navigationDestination(for: AppRoute.self) { route in
                switch route { ... }
            }
        }
    }
}
### 2.4 Permissions Required
* Local Network access (required for device discovery and Mac connection)
* Location (When in Use - for WiFi SSID)
* Background App Refresh
* Notifications

⠀
## 3. iOS 26 Liquid Glass Design Implementation
iOS 26 introduces the Liquid Glass design language - a translucent material system that creates depth-aware, reflective surfaces. This section defines how to implement Liquid Glass throughout the app.
### 3.1 Liquid Glass APIs
**Primary Glass Effect Modifier**
// Apply glass effect to any view
.glassEffect()

// With custom configuration
.glassEffect(.regular)
.glassEffect(.thin)
.glassEffect(.thick)
**Coordinated Glass Transitions**
// Use glassEffectID for coordinated animations
@Namespace private var glassNamespace

CardView()
    .glassEffect()
    .glassEffectID("wifiCard", in: glassNamespace)
**Glass Effect Container**
// Establish container for unified glass blending
GlassEffectContainer {
    VStack {
        WiFiCard()
            .glassEffect()
        GatewayCard()
            .glassEffect()
    }
}
### 3.2 Glass Card Component
Standard reusable glass card component for all dashboard cards.
struct GlassCard<Content: View>: View {
    let content: Content
    @Namespace private var cardNamespace
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        content
            .padding()
            .glassEffect()
            .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}
### 3.3 Deprecated Glass Patterns (DO NOT USE)
The following legacy patterns should NOT be used:
// ❌ OLD PATTERN - DO NOT USE
~~.background(.ultraThinMaterial)~~
~~.background(Color.white.opacity(0.1))~~
~~.overlay(RoundedRectangle(...).stroke(...))~~

// ✓ NEW PATTERN - USE THIS
.glassEffect()
### 3.4 Color Palette
* **Background:** Dynamic gradient adapts to system appearance
* **Glass surfaces:** System-provided via .glassEffect()
* **Primary accent:** Cyan (#06B6D4) / Color.cyan
* **Success:** Emerald (#10B981) / Color.green
* **Warning:** Amber (#F59E0B) / Color.orange
* **Error:** Red (#EF4444) / Color.red
* **Text primary:** Color.primary (adapts to appearance)
* **Text secondary:** Color.secondary

⠀3.5 Typography
* **Large titles:** .font(.largeTitle.bold())
* **Card headers:** .font(.headline)
* **Body text:** .font(.subheadline)
* **Captions:** .font(.caption).foregroundStyle(.secondary)
* **Monospace:** .font(.system(.body, design: .monospaced))

⠀
## 4. Feature Specifications
### 4.1 Connection Modes
**4.1.1 Paired Mode (Connected to Mac)**
* Auto-discover NetMon Mac on local network via Bonjour
* Real-time data sync from Mac
* Remote tool execution on Mac
* Full monitoring data access

⠀**4.1.2 Standalone Mode**
* Independent network monitoring from iOS device
* On-device WiFi analysis
* Local network device scanning
* Built-in network tools

⠀**4.1.3 Remote Mode (CloudKit)**
* Access Mac data when not on same network
* View last synced statistics
* Push notifications for alerts

⠀4.2 Dashboard Screen
Main screen displaying network status in Glass Cards. Includes: Session Card, WiFi Connection Card, Gateway Card, ISP Card, Target Summary Card, and Local Devices Card.
### 4.3 Network Map Screen
Visual radial topology with gateway at center, animated connection lines, color-coded device status (green=active, gray=idle, red=offline), and device detail sheets.
### 4.4 Tools Screen
Grid of network tools including: Ping, Traceroute, DNS Lookup, Port Scanner, Bonjour Discovery, Speed Test, WHOIS Lookup, Wake on LAN.
### 4.5 Settings Screen
Connection Settings, Monitoring Settings, Notifications, Appearance, Data & Privacy, About.
### 4.6 Widgets
* **Small Widget:** Network status, WiFi name, signal indicator
* **Medium Widget:** WiFi info, gateway latency, target count, public IP
* **Large Widget:** Full summary, target list, device count

⠀5. UI Layout & Navigation
### 5.1 Tab Bar Structure
Three-tab navigation: Dashboard, Map, Tools. Settings accessible via gear icon.
### 5.2 Navigation Patterns
* **Tab switching:** Bottom tab bar with 3 tabs
* **Detail views:** Modal sheets (.sheet modifier)
* **Tool execution:** Full-screen modal or sheet
* **Settings:** NavigationStack push from gear icon
* **Refresh:** Pull-to-refresh on Dashboard and Device list

⠀6. Data Models
### 6.1 SwiftData Models
@Model
final class LocalDevice {
    @Attribute(.unique) var id: UUID
    var ipAddress: String
    var macAddress: String
    var hostname: String?
    var vendor: String?
    var deviceType: DeviceType
    var customName: String?
    var status: DeviceStatus
    var firstSeen: Date
    var lastSeen: Date
}
### 6.2 Value Types
struct NetworkStatus: Sendable {
    let connectionType: ConnectionType
    let ssid: String?
    let signalStrength: Int?
    let signalDBm: Int?
    let channel: Int?
    let gatewayIP: String?
    let publicIP: String?
    let updatedAt: Date
}
## 7. Performance Requirements
* App launch: < 1 second to interactive
* Dashboard load: < 0.5 seconds
* Network scan: < 20 seconds for /24
* Memory usage: < 100MB typical
* Battery: < 2% per hour monitoring
* Smooth 60fps glass animations

⠀8. SwiftUI Best Practices Summary
### 8.1 State Management Checklist
* ✓ Use @Observable for all view models
* ✓ Use @State to own @Observable objects
* ✓ Use @Bindable for two-way bindings
* ✓ Use @Environment(Type.self) for DI
* ✓ Use async/await, not Combine
* ✓ Use .task { } for async work

⠀8.2 iOS 26 Design Checklist
* ✓ Use .glassEffect() for all cards
* ✓ Use .glassEffectID() for transitions
* ✓ Use GlassEffectContainer for grouping
* ✓ Use NavigationStack (not NavigationView)
* ✓ Use system colors for adaptability

⠀8.3 Anti-Patterns to Avoid
* ✗ ObservableObject + @Published
* ✗ @StateObject or @ObservedObject
* ✗ @EnvironmentObject
* ✗ Combine pipelines for UI
* ✗ .ultraThinMaterial (use .glassEffect)
* ✗ Manual glass overlays/borders
* ✗ NavigationView (deprecated)
