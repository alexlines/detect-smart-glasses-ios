import CoreBluetooth

final class BLEScanner: NSObject, BLEScannerProtocol {
    weak var delegate: BLEScannerDelegate?
    private(set) var isScanning = false

    private var centralManager: CBCentralManager!
    private var pendingConfig: ScanConfig?

    override init() {
        super.init()
        // nil queue → dispatches to main queue
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }

    func startScanning(config: ScanConfig) {
        pendingConfig = config
        guard centralManager.state == .poweredOn else { return }
        let options: [String: Any] = [
            CBCentralManagerScanOptionAllowDuplicatesKey: config.allowDuplicates
        ]
        // nil service UUIDs → scan all advertisers
        centralManager.scanForPeripherals(withServices: nil, options: options)
        isScanning = true
    }

    func stopScanning() {
        centralManager.stopScan()
        isScanning = false
        pendingConfig = nil
    }
}

extension BLEScanner: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        let state = mapState(central.state)
        delegate?.scanner(self, didUpdateState: state)

        if central.state == .poweredOn, let config = pendingConfig {
            startScanning(config: config)
        } else if central.state != .poweredOn, isScanning {
            isScanning = false
        }
    }

    func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let manufacturerData = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data
        let advertisement = RawAdvertisement(
            peripheralID: peripheral.identifier,
            peripheralName: peripheral.name,
            manufacturerData: manufacturerData,
            rssi: RSSI.intValue
        )
        delegate?.scanner(self, didReceiveAdvertisement: advertisement)
    }

    private func mapState(_ state: CBManagerState) -> BLEScannerState {
        switch state {
        case .unknown:      return .unknown
        case .resetting:    return .resetting
        case .unsupported:  return .unsupported
        case .unauthorized: return .unauthorized
        case .poweredOff:   return .poweredOff
        case .poweredOn:    return .poweredOn
        @unknown default:   return .unknown
        }
    }
}
