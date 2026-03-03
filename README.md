# BluetoothAdvDetector

An iOS app that scans BLE advertisements in the foreground and alerts you when a device from a known smart glasses manufacturer is detected nearby.

Detection is based on matching the **Company ID** field in manufacturer-specific BLE advertisement data against a curated target list. MAC address randomisation and unstable service UUIDs make company ID + RSSI threshold the most viable detection signal.

> **Inspired by** [yj_nearbyglasses](https://github.com/yjeanrenaud/yj_nearbyglasses) — the original idea for detecting smart glasses via BLE company IDs comes from that project.

---

## Requirements

| Requirement | Version |
|-------------|---------|
| Xcode | 16.0+ |
| iOS deployment target | 17.0+ |
| Swift | 5.9+ |
| Device | iPhone (BLE scanning requires real hardware for end-to-end testing) |

---

## Target Company IDs

| Company ID | Notes |
|------------|-------|
| `0x01AB` | smart eyeglass manufacturer A |
| `0x058E` | smart eyeglass manufacturer B |
| `0x0D53` | smart eyeglass manufacturer C |

These are matched against the little-endian Company ID bytes at the start of the `CBAdvertisementDataManufacturerDataKey` data blob, per the Bluetooth SIG spec.

---

## Getting Started

1. Clone the repo and open the project:
   ```
   git clone <repo-url>
   open BluetoothAdvDetector/BluetoothAdvDetector.xcodeproj
   ```

2. Select your team under **Signing & Capabilities** (required for sideloading).

3. Set a unique bundle identifier if needed (default: `com.example.BluetoothAdvDetector`).

4. Build and run on a physical iPhone — Bluetooth scanning does not work in the Simulator.

5. Tap **Start Scanning** and grant Bluetooth permission when prompted.

---

## Project Structure

```
BluetoothAdvDetector/
├── BluetoothAdvDetector.xcodeproj/
└── BluetoothAdvDetector/                  ← Main app target
    ├── BluetoothAdvDetectorApp.swift
    ├── AppDelegate.swift
    ├── Info.plist
    ├── Models/
    │   ├── CompanyID.swift
    │   ├── DetectedDevice.swift
    │   └── ScanConfig.swift
    ├── Parsing/
    │   └── AdvertisementParser.swift
    ├── Detection/
    │   ├── DetectionEngine.swift
    │   └── DetectionResult.swift
    ├── BLE/
    │   ├── BLEScannerDelegate.swift
    │   ├── BLEScannerProtocol.swift
    │   └── BLEScanner.swift
    ├── Alerts/
    │   └── AlertCoordinator.swift
    ├── WatchBridge/
    │   └── WatchSessionManager.swift
    ├── ViewModel/
    │   └── ScanViewModel.swift
    └── UI/
        ├── ContentView.swift
        ├── ScanStatusView.swift
        ├── DetectionListView.swift
        ├── DetectionRowView.swift
        └── SettingsView.swift
```

---

## Architecture

The app is structured around a testability seam that keeps CoreBluetooth out of business logic:

```
BLEScanner (CBCentralManager)
    │  RawAdvertisement / BLEScannerState
    ▼
ScanViewModel (@MainActor)
    │
    ├── AdvertisementParser   (pure: Data → CompanyID?)
    ├── DetectionEngine       (pure: CompanyID? + RSSI + config → DetectionResult)
    ├── AlertCoordinator      (haptic + UNUserNotificationCenter)
    └── WatchSessionManager   (Phase 1: no-op stub)
```

- **Parsing and Detection** layers are pure functions with no hardware dependencies — fully testable without a device.
- **BLEScanner** translates CoreBluetooth types to framework-free `RawAdvertisement` structs before calling the delegate, keeping the ViewModel and tests CoreBluetooth-free.
- **ScanViewModel** is `@MainActor`; delegate callbacks hop back via `Task { @MainActor in … }`.

---

## RSSI Threshold

Default: **-75 dBm** (approximately 5–8 m in open air, roughly one room).

Configurable in **Settings** using a slider from -100 to -40 dBm. The value is persisted in `UserDefaults` under the key `rssiThreshold`.

The threshold comparison is `>=`: a device must report an RSSI *at or above* the threshold to trigger an alert.

---

## Running Tests

All 38 unit tests run in the Simulator — no physical device required:

```
xcodebuild test \
  -project BluetoothAdvDetector/BluetoothAdvDetector.xcodeproj \
  -scheme BluetoothAdvDetector \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

Or use **⌘U** in Xcode.

Test coverage:

| Suite | Cases | Focus |
|-------|-------|-------|
| `AdvertisementParserTests` | 12 | Little-endian parsing, edge cases |
| `DetectionEngineTests` | 10 | Threshold boundary, all target IDs |
| `ScanViewModelTests` | 14 | Deduplication, alert triggering, config |
| `WatchSessionManagerTests` | 2 | No-crash smoke tests |

---

## End-to-End Verification

To verify detection on a real device without smart glasses:

1. Install **nRF Connect** (Nordic Semiconductor) on a second iPhone or Android device.
2. Configure it to advertise with manufacturer-specific data: `AB 01` (company ID `0x01AB`, little-endian) followed by any payload bytes.
3. Run BluetoothAdvDetector on another iPhone within range.
4. You should see a haptic alert and a notification banner when the advertisement is detected.

---

## Privacy

- Requires **Bluetooth** permission (`NSBluetoothAlwaysUsageDescription`).
- No location data is collected in Phase 1.
- No data leaves the device. No analytics, no network requests.
- Background scanning is **not** enabled in Phase 1 — the app must be in the foreground to scan.
