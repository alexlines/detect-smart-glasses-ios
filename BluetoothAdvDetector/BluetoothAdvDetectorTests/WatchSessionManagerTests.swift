import XCTest
@testable import BluetoothAdvDetector

final class WatchSessionManagerTests: XCTestCase {
    private func makeFakeDevice() -> DetectedDevice {
        DetectedDevice(
            id: UUID(),
            peripheralID: UUID(),
            companyID: CompanyID(rawValue: 0x01AB),
            rssi: -60,
            detectedAt: Date(),
            name: "TestDevice"
        )
    }

    func testSendDetectionDoesNotCrash() {
        let manager = WatchSessionManager()
        XCTAssertNoThrow(manager.sendDetection(makeFakeDevice()))
    }

    func testActivateIsNoop() {
        // WatchSessionManager is a no-op stub in Phase 1; instantiation and calling sendDetection
        // must not throw or crash
        let manager = WatchSessionManager()
        let device = makeFakeDevice()
        manager.sendDetection(device)  // no assertion needed beyond no crash
    }
}
