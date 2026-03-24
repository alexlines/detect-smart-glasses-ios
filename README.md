# Detect Smart Glasses (iOS)

An iOS app that scans BLE advertisements in the foreground and alerts you when a device from a known smart glasses manufacturer is detected nearby.

Detection is based on matching the **Company ID** field in manufacturer-specific BLE advertisement data against a curated target list. MAC address randomisation and unstable service UUIDs make company ID + RSSI threshold the most viable detection signal.

See the hardware section below for testing with a raspberry Pico or nRF52840 if you don't have any smart glasses on hand.

> **Inspired by** [yj_nearbyglasses](https://github.com/yjeanrenaud/yj_nearbyglasses) — the original idea for detecting smart glasses via BLE company IDs comes from that project, which was Android-only so I wanted to create an iOS proof-of-concept. As a poc it works fine but is definitely not ready for primetime and only really works when running in the foreground. 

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
detect-smart-glasses-ios/
├── BluetoothAdvDetector/                  ← Xcode project
│   ├── BluetoothAdvDetector.xcodeproj/
│   └── BluetoothAdvDetector/              ← Main app target
│       ├── BluetoothAdvDetectorApp.swift
│       ├── AppDelegate.swift
│       ├── Info.plist
│       ├── Models/
│       │   ├── CompanyID.swift
│       │   ├── DetectedDevice.swift
│       │   └── ScanConfig.swift
│       ├── Parsing/
│       │   └── AdvertisementParser.swift
│       ├── Detection/
│       │   ├── DetectionEngine.swift
│       │   └── DetectionResult.swift
│       ├── BLE/
│       │   ├── BLEScannerDelegate.swift
│       │   ├── BLEScannerProtocol.swift
│       │   └── BLEScanner.swift
│       ├── Alerts/
│       │   └── AlertCoordinator.swift
│       ├── WatchBridge/
│       │   └── WatchSessionManager.swift
│       ├── ViewModel/
│       │   └── ScanViewModel.swift
│       └── UI/
│           ├── ContentView.swift
│           ├── ScanStatusView.swift
│           ├── DetectionListView.swift
│           ├── DetectionRowView.swift
│           └── SettingsView.swift
└── test-hardware/                         ← BLE test advertisers
    ├── pico/
    │   └── ble_adv_test.py                ← MicroPython, Raspberry Pi Pico W
    └── xiao-nrf52840/                     ← Zephyr C app, Seeed XIAO nRF52840
        ├── CMakeLists.txt
        ├── prj.conf
        └── src/
            └── main.c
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

### Option A — nRF Connect (no extra hardware)

1. Install **nRF Connect** (Nordic Semiconductor) on a second iPhone or Android device.
2. Configure it to advertise with manufacturer-specific data: `AB 01` (company ID `0x01AB`, little-endian) followed by any payload bytes.
3. Run BluetoothAdvDetector on another iPhone within range.
4. You should see a haptic alert and a notification banner when the advertisement is detected.

### Option B — Raspberry Pi Pico W (`test-hardware/pico/`)

Flash MicroPython onto the Pico W, then copy `ble_adv_test.py` to the board using Thonny or `mpremote`. The script advertises one company ID at a time (edit `COMPANY_ID` at the top to switch between `0x01AB`, `0x058E`, and `0x0D53`).

```
mpremote cp test-hardware/pico/ble_adv_test.py :main.py
mpremote run :main.py
```

### Option C — Seeed XIAO nRF52840 Sense (`test-hardware/xiao-nrf52840/`)

A Zephyr RTOS application that cycles through all three company IDs automatically, advertising each for 5 seconds before switching. The green LED blinks while the device is running. The app will show the advertising device as **Test Device 1**, **Test Device 2**, or **Test Device 3** depending on which company ID is active.

#### Toolchain setup (one-time)

Requires [Homebrew](https://brew.sh), Python (`uv`), and the [Zephyr SDK](https://github.com/zephyrproject-rtos/sdk-ng/releases).

> **Note:** The `.venv` and `requirements.txt` in the project root are for the hardware testing components only — they are not needed to build or run the iOS app.

```bash
# System dependencies
brew install cmake ninja dtc

# Python environment (from project root)
uv venv && source .venv/bin/activate
uv pip install -r requirements.txt

# Zephyr workspace (~1.5 GB download)
west init ~/zephyrproject
cd ~/zephyrproject && west update && west zephyr-export
uv pip install -r ~/zephyrproject/zephyr/scripts/requirements.txt

# Zephyr SDK — download macOS arm64 minimal bundle from the releases page above,
# extract it, then run:
cd ~/zephyr-sdk-0.17.4 && ./setup.sh -t arm-zephyr-eabi
```

#### Building

`west build` must be run from inside the Zephyr workspace because west locates the workspace by searching upward for a `.west` directory. Use `-s` to point at the app source:

```bash
source .venv/bin/activate   # activate venv if not already active
cd ~/zephyrproject
west build -b xiao_ble/nrf52840/sense \
    -s /path/to/detect-smart-glasses-ios/test-hardware/xiao-nrf52840/ \
    --no-sysbuild
```

After a board target change or other structural change, delete `~/zephyrproject/build` before rebuilding.

#### Flashing

Double-press the reset button — the board mounts as **XIAO-SENSE**. Use `cp` rather than Finder (Finder may report a spurious read/write error even when the copy succeeds, but `cp` works reliably):

```bash
cp ~/zephyrproject/build/zephyr/zephyr.uf2 /Volumes/XIAO-SENSE/
```

The drive unmounts automatically and the device reboots into the new firmware. Connect a serial terminal at 115200 baud to see which company ID is currently advertising.

---

## Privacy

- Requires **Bluetooth** permission (`NSBluetoothAlwaysUsageDescription`).
- No location data is collected in Phase 1.
- No data leaves the device. No analytics, no network requests.
- Background scanning is **not** enabled in Phase 1 — the app must be in the foreground to scan.
