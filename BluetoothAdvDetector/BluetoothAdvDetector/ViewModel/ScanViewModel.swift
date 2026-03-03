import Foundation

@MainActor
final class ScanViewModel: ObservableObject {
    @Published private(set) var scannerState: BLEScannerState = .unknown
    @Published private(set) var isScanning = false
    @Published private(set) var detections: [DetectedDevice] = []
    @Published private(set) var statusMessage = "Initializing…"

    private let scanner: BLEScannerProtocol
    private let alertCoordinator: AlertCoordinatorProtocol
    private let watchSession: WatchSessionManaging
    private var config: ScanConfig

    init(
        scanner: BLEScannerProtocol,
        alertCoordinator: AlertCoordinatorProtocol,
        watchSession: WatchSessionManaging,
        config: ScanConfig = .default
    ) {
        self.scanner = scanner
        self.alertCoordinator = alertCoordinator
        self.watchSession = watchSession
        self.config = config
        scanner.delegate = self
        alertCoordinator.requestNotificationAuthorization()
    }

    // MARK: - Intents

    func toggleScanning() {
        if isScanning {
            scanner.stopScanning()
            isScanning = false
            statusMessage = "Scanning stopped"
        } else {
            scanner.startScanning(config: config)
            if scannerState == .poweredOn {
                isScanning = true
                statusMessage = "Scanning…"
            }
        }
    }

    func clearDetections() {
        detections = []
    }

    func updateThreshold(_ newThreshold: Int) {
        config.rssiThreshold = newThreshold
        UserDefaults.standard.set(newThreshold, forKey: "rssiThreshold")
        if isScanning {
            scanner.stopScanning()
            scanner.startScanning(config: config)
        }
    }

    // MARK: - Private helpers

    private func handle(advertisement: RawAdvertisement) {
        let companyID = advertisement.manufacturerData.flatMap {
            AdvertisementParser.extractCompanyID(fromManufacturerData: $0)
        }
        let result = DetectionEngine.evaluate(
            companyID: companyID,
            rssi: advertisement.rssi,
            config: config
        )

        guard case .match(let cid, let rssi) = result else { return }

        // Deduplication: skip if peripheralID already seen this session
        guard !detections.contains(where: { $0.peripheralID == advertisement.peripheralID }) else { return }

        let device = DetectedDevice(
            id: UUID(),
            peripheralID: advertisement.peripheralID,
            companyID: cid,
            rssi: rssi,
            detectedAt: Date(),
            name: advertisement.peripheralName
        )

        detections.insert(device, at: 0) // newest first
        alertCoordinator.triggerAlert(for: device)
        watchSession.sendDetection(device)
    }
}

// MARK: - BLEScannerDelegate

extension ScanViewModel: BLEScannerDelegate {
    nonisolated func scanner(_ scanner: BLEScannerProtocol, didUpdateState state: BLEScannerState) {
        Task { @MainActor in
            self.scannerState = state
            switch state {
            case .poweredOn:
                statusMessage = isScanning ? "Scanning…" : "Ready"
            case .poweredOff:
                isScanning = false
                statusMessage = "Bluetooth is off"
            case .unauthorized:
                isScanning = false
                statusMessage = "Bluetooth access denied"
            case .unsupported:
                statusMessage = "Bluetooth unsupported"
            case .resetting:
                statusMessage = "Bluetooth resetting…"
            case .unknown:
                statusMessage = "Initializing…"
            }
        }
    }

    nonisolated func scanner(_ scanner: BLEScannerProtocol, didReceiveAdvertisement advertisement: RawAdvertisement) {
        Task { @MainActor in
            self.handle(advertisement: advertisement)
        }
    }
}
