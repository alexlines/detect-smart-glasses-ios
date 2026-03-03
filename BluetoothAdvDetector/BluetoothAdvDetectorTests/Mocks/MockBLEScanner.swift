import Foundation
@testable import BluetoothAdvDetector

final class MockBLEScanner: BLEScannerProtocol {
    weak var delegate: BLEScannerDelegate?
    private(set) var isScanning = false
    private(set) var startScanningCallCount = 0
    private(set) var stopScanningCallCount = 0
    private(set) var lastConfig: ScanConfig?

    func startScanning(config: ScanConfig) {
        startScanningCallCount += 1
        lastConfig = config
        isScanning = true
    }

    func stopScanning() {
        stopScanningCallCount += 1
        isScanning = false
    }

    // MARK: - Test helpers

    func simulateStateChange(_ state: BLEScannerState) {
        delegate?.scanner(self, didUpdateState: state)
    }

    func simulateAdvertisement(
        peripheralID: UUID,
        name: String?,
        manufacturerData: Data?,
        rssi: Int
    ) {
        let adv = RawAdvertisement(
            peripheralID: peripheralID,
            peripheralName: name,
            manufacturerData: manufacturerData,
            rssi: rssi
        )
        delegate?.scanner(self, didReceiveAdvertisement: adv)
    }

    func simulateTargetDevice(companyID: CompanyID, rssi: Int = -60) {
        // Build little-endian manufacturer data from company ID
        let lsb = UInt8(companyID.rawValue & 0xFF)
        let msb = UInt8((companyID.rawValue >> 8) & 0xFF)
        let data = Data([lsb, msb])
        simulateAdvertisement(
            peripheralID: UUID(),
            name: "TestDevice",
            manufacturerData: data,
            rssi: rssi
        )
    }
}
