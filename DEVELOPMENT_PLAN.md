# Detect Smart Glasses (iOS) — Development Plan

## Background

Consumer smart glasses advertise over BLE and are identifiable by a stable **Company ID** embedded in the manufacturer-specific data field of their advertisement packets. MAC address randomisation makes device tracking unreliable, and service UUIDs are absent or unstable on these devices, so the Company ID + RSSI signal-strength threshold is the most viable detection approach available to a sandboxed iOS app.

The plan is structured in two phases. Phase 1 delivers a working foreground scanner with local alerts. Phase 2 adds Apple Watch integration, location saving, and background scanning.

---

## Target Company IDs

| Company ID | Description |
|------------|-------------|
| `0x01AB` | smart eyeglass manufacturer A |
| `0x058E` | smart eyeglass manufacturer B |
| `0x0D53` | smart eyeglass manufacturer C |

Company IDs are stored as little-endian 16-bit values in bytes [0:1] of `CBAdvertisementDataManufacturerDataKey` data, per the Bluetooth Core Specification.

---

## Phase 1 — Foreground Scanner (complete)

### Goals
- Scan BLE advertisements continuously in the foreground.
- Parse the Company ID from manufacturer-specific data.
- Alert the user (haptic + local notification banner) when a target device is detected within the RSSI threshold.
- Provide a minimal, functional UI: status indicator, detection list, settings.
- Full unit test coverage of all business logic (38 tests, no device required).

### Architecture

```
BLEScanner (CBCentralManager)
    │  RawAdvertisement / BLEScannerState  (CoreBluetooth-free types)
    ▼
ScanViewModel (@MainActor ObservableObject)
    │
    ├── AdvertisementParser   pure: [String:Any] | Data → CompanyID?
    ├── DetectionEngine       pure: CompanyID? + RSSI + ScanConfig → DetectionResult
    ├── AlertCoordinator      haptic (UINotificationFeedbackGenerator) +
    │                         local notification (UNUserNotificationCenter)
    └── WatchSessionManager   Phase 1: no-op stub
```

The BLE abstraction seam (`BLEScannerProtocol` / `BLEScannerDelegate`) translates CoreBluetooth types into framework-free `RawAdvertisement` structs before they reach the ViewModel. This keeps all business logic testable without hardware.

### Key decisions

**RSSI threshold default: -75 dBm**
Catches devices within approximately 5–8 m in open air (one room). Configurable from -100 to -40 dBm. Persisted in `UserDefaults`. Threshold comparison is `>=` (at-or-above triggers an alert).

**No background scanning**
`bluetooth-central` is absent from `UIBackgroundModes` in Phase 1. The scanner only runs while the app is in the foreground.

**Deduplication per session**
Once a `peripheralID` appears in the detections list it is not re-alerted for the duration of the current scanning session. Calling `clearDetections()` resets the session.

**Foreground notification display**
`AppDelegate` implements `UNUserNotificationCenterDelegate.willPresent(_:withCompletionHandler:)` returning `.banner` so alerts appear even when the app is frontmost.

**Scan with nil service UUIDs**
`CBCentralManager.scanForPeripherals(withServices: nil, …)` sees all nearby BLE advertisers regardless of declared services.

### UI (Phase 1)

```
ContentView
├── ScanStatusView       pulsing coloured dot + status text
├── Start / Stop button  disabled when BT is unavailable
├── DetectionListView    list of detected devices, newest first; Clear button
│   └── DetectionRowView name · company ID · time · RSSI (colour-coded)
└── .sheet SettingsView  RSSI threshold slider + target ID list
```

### Test suite

| Suite | Cases | Notes |
|-------|-------|-------|
| `AdvertisementParserTests` | 12 | Pure `Data → CompanyID?`, no BLE |
| `DetectionEngineTests` | 10 | Threshold boundary (`>=`), all three target IDs, custom config |
| `ScanViewModelTests` | 14 | `@MainActor async`, `MockBLEScanner`, deduplication, alert triggering |
| `WatchSessionManagerTests` | 2 | No-crash smoke tests for Phase 1 stub |

### Deliverables
- [x] All Swift sources type-check against iOS 17 SDK
- [x] 38 unit tests (Simulator, no device required)
- [x] `NSBluetoothAlwaysUsageDescription` in Info.plist
- [x] Xcode project with app target + test target

---

## Phase 2 — Apple Watch + Location + Background (planned)

### Goals
- Mirror detections to a paired Apple Watch in real time.
- Save GPS coordinates for each detection.
- Scan in the background (screen off / app suspended).
- Add RSSI proximity meter to the detection row.
- Persist detection history across app launches.

### Feature breakdown

#### 2a — Apple Watch integration

**Integration point:** `WatchSessionManager.sendDetection(_:)` body only — no other code changes needed.

Implementation:
```swift
import WatchConnectivity

final class WatchSessionManager: NSObject, WatchSessionManaging, WCSessionDelegate {
    override init() {
        super.init()
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
    }

    func sendDetection(_ device: DetectedDevice) {
        guard WCSession.default.isReachable else { return }
        WCSession.default.sendMessage([
            "companyID": device.companyID.rawValue,
            "rssi": device.rssi,
            "name": device.name ?? "",
            "detectedAt": device.detectedAt.timeIntervalSince1970,
        ], replyHandler: nil, errorHandler: nil)
    }
}
```

A separate watchOS target receives the message and shows a haptic + crown notification on the Watch face.

#### 2b — Location saving

**Integration point:** Add `CLLocationCoordinate2D?` to `DetectedDevice` (additive, backward-compatible). Inject a `LocationProviderProtocol` into `ScanViewModel`.

```swift
// DetectedDevice.swift — add:
let coordinate: CLLocationCoordinate2D?

// LocationProviderProtocol.swift — new file:
protocol LocationProviderProtocol: AnyObject {
    var currentLocation: CLLocationCoordinate2D? { get }
}
```

`ScanViewModel` calls `locationProvider.currentLocation` when building a `DetectedDevice`. `CLLocationManager` is the real implementation; a mock is used in tests.

`Info.plist` additions required:
- `NSLocationWhenInUseUsageDescription`

#### 2c — Background scanning

**Integration point:** `Info.plist` only + a new `willRestoreState` handler in `BLEScanner`.

Steps:
1. Add `bluetooth-central` to `UIBackgroundModes` in Info.plist.
2. Pass a stable `CBCentralManagerOptionRestoreIdentifierKey` when initialising `CBCentralManager`.
3. Implement `centralManager(_:willRestoreState:)` in `BLEScanner` to resume scanning after state restoration.
4. Ensure `AppDelegate` requests `UNAuthorizationOptions` including `.alert` and `.criticalAlert` for background alerts.

Note: Background BLE scanning on iOS 17+ requires the app to have been granted "Always On" Bluetooth — the system may throttle scan intervals when the screen is off.

#### 2d — RSSI proximity meter

**Integration point:** `DetectionRowView` only — additive UI change.

A `ProximityMeterView` (e.g. a segmented signal-bars indicator) maps RSSI to an approximate distance band:

| RSSI | Estimated distance |
|------|--------------------|
| ≥ -50 dBm | < 1 m (very close) |
| -65 to -50 dBm | ~2 m |
| -75 to -65 dBm | ~5 m |
| -85 to -75 dBm | ~10 m |
| < -85 dBm | > 15 m |

#### 2e — Detection history persistence

**Integration point:** Back `ScanViewModel.detections` with a `DetectionRepository` protocol.

```swift
protocol DetectionRepository: AnyObject {
    func load() -> [DetectedDevice]
    func append(_ device: DetectedDevice)
    func clear()
}
```

Real implementation uses `Codable` + `FileManager` (or SwiftData). A mock is used in tests. `ScanViewModel` is injected with the repository and calls `load()` on init.

### Phase 2 integration summary

| Feature | Files changed |
|---------|---------------|
| Watch | `WatchSessionManager.swift` body only |
| Location | `DetectedDevice.swift` (add field), new `LocationProvider.swift`, `ScanViewModel.swift` (inject) |
| Background | `Info.plist` (add background mode), `BLEScanner.swift` (add restore handler) |
| Proximity meter | `DetectionRowView.swift` (add sub-view), new `ProximityMeterView.swift` |
| History DB | New `DetectionRepository.swift`, `ScanViewModel.swift` (inject + call) |

No refactoring of existing Phase 1 code is required for any Phase 2 feature.

---

## Implementation Order (Phase 1, completed)

1. Models — `CompanyID`, `DetectedDevice`, `ScanConfig`
2. `AdvertisementParser` + `AdvertisementParserTests`
3. `DetectionResult` + `DetectionEngine` + `DetectionEngineTests`
4. `BLEScannerDelegate.swift` — shared types (`BLEScannerState`, `RawAdvertisement`)
5. `BLEScannerProtocol` + `MockBLEScanner`
6. `AlertCoordinatorProtocol` + `MockAlertCoordinator`
7. `WatchSessionManaging` + `MockWatchSessionManager`
8. `ScanViewModel` + `ScanViewModelTests`
9. `BLEScanner` — real `CBCentralManager` implementation
10. UI layer — `ContentView`, sub-views, `SettingsView`
11. `AppDelegate` — foreground notification display
12. `Info.plist` and entitlements
13. `WatchSessionManagerTests`
