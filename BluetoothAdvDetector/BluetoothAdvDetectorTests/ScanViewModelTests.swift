import XCTest
@testable import BluetoothAdvDetector

@MainActor
final class ScanViewModelTests: XCTestCase {
    private var mockScanner: MockBLEScanner!
    private var mockAlert: MockAlertCoordinator!
    private var mockWatch: MockWatchSessionManager!
    private var viewModel: ScanViewModel!

    override func setUp() {
        super.setUp()
        mockScanner = MockBLEScanner()
        mockAlert = MockAlertCoordinator()
        mockWatch = MockWatchSessionManager()
        viewModel = ScanViewModel(
            scanner: mockScanner,
            alertCoordinator: mockAlert,
            watchSession: mockWatch
        )
    }

    // MARK: - Initial state

    func testInitialState() {
        XCTAssertFalse(viewModel.isScanning)
        XCTAssertEqual(viewModel.scannerState, .unknown)
    }

    // MARK: - Scanning toggle

    func testToggleStartsScanning() async {
        mockScanner.simulateStateChange(.poweredOn)
        await Task.yield()
        viewModel.toggleScanning()
        await Task.yield()
        XCTAssertTrue(viewModel.isScanning)
    }

    func testToggleStopsScanning() async {
        mockScanner.simulateStateChange(.poweredOn)
        await Task.yield()
        viewModel.toggleScanning()  // start
        await Task.yield()
        viewModel.toggleScanning()  // stop
        await Task.yield()
        XCTAssertFalse(viewModel.isScanning)
    }

    func testPoweredOffStopsScanning() async {
        mockScanner.simulateStateChange(.poweredOn)
        await Task.yield()
        viewModel.toggleScanning()
        await Task.yield()
        mockScanner.simulateStateChange(.poweredOff)
        await Task.yield()
        XCTAssertFalse(viewModel.isScanning)
    }

    func testUnauthorizedStatusMessage() async {
        mockScanner.simulateStateChange(.unauthorized)
        await Task.yield()
        XCTAssertTrue(viewModel.statusMessage.lowercased().contains("denied"),
                      "Expected status message to mention 'denied', got: \(viewModel.statusMessage)")
    }

    // MARK: - Detection

    func testMatchAddsDetection() async {
        mockScanner.simulateStateChange(.poweredOn)
        await Task.yield()
        viewModel.toggleScanning()
        await Task.yield()
        mockScanner.simulateTargetDevice(companyID: CompanyID(rawValue: 0x01AB), rssi: -60)
        await Task.yield()
        XCTAssertEqual(viewModel.detections.count, 1)
    }

    func testDuplicatePeripheralNotAdded() async {
        mockScanner.simulateStateChange(.poweredOn)
        await Task.yield()
        viewModel.toggleScanning()
        await Task.yield()
        let pid = UUID()
        let data = Data([0xAB, 0x01])
        mockScanner.simulateAdvertisement(peripheralID: pid, name: nil, manufacturerData: data, rssi: -60)
        await Task.yield()
        mockScanner.simulateAdvertisement(peripheralID: pid, name: nil, manufacturerData: data, rssi: -60)
        await Task.yield()
        XCTAssertEqual(viewModel.detections.count, 1)
    }

    func testBelowThresholdNotAdded() async {
        mockScanner.simulateStateChange(.poweredOn)
        await Task.yield()
        viewModel.toggleScanning()
        await Task.yield()
        mockScanner.simulateTargetDevice(companyID: CompanyID(rawValue: 0x01AB), rssi: -90)
        await Task.yield()
        XCTAssertEqual(viewModel.detections.count, 0)
    }

    func testNonTargetNotAdded() async {
        mockScanner.simulateStateChange(.poweredOn)
        await Task.yield()
        viewModel.toggleScanning()
        await Task.yield()
        // Unknown company ID
        let data = Data([0xAD, 0xDE]) // 0xDEAD
        mockScanner.simulateAdvertisement(peripheralID: UUID(), name: nil, manufacturerData: data, rssi: -60)
        await Task.yield()
        XCTAssertEqual(viewModel.detections.count, 0)
    }

    func testMatchTriggersAlert() async {
        mockScanner.simulateStateChange(.poweredOn)
        await Task.yield()
        viewModel.toggleScanning()
        await Task.yield()
        mockScanner.simulateTargetDevice(companyID: CompanyID(rawValue: 0x01AB), rssi: -60)
        await Task.yield()
        XCTAssertEqual(mockAlert.triggerCallCount, 1)
    }

    func testClearDetections() async {
        mockScanner.simulateStateChange(.poweredOn)
        await Task.yield()
        viewModel.toggleScanning()
        await Task.yield()
        mockScanner.simulateTargetDevice(companyID: CompanyID(rawValue: 0x01AB), rssi: -60)
        await Task.yield()
        mockScanner.simulateTargetDevice(companyID: CompanyID(rawValue: 0x058E), rssi: -60)
        await Task.yield()
        XCTAssertEqual(viewModel.detections.count, 2)
        viewModel.clearDetections()
        XCTAssertEqual(viewModel.detections.count, 0)
    }

    func testDetectionsOrderedNewestFirst() async {
        mockScanner.simulateStateChange(.poweredOn)
        await Task.yield()
        viewModel.toggleScanning()
        await Task.yield()
        let data1 = Data([0xAB, 0x01])
        let data2 = Data([0x8E, 0x05])
        mockScanner.simulateAdvertisement(peripheralID: UUID(), name: "First", manufacturerData: data1, rssi: -60)
        await Task.yield()
        mockScanner.simulateAdvertisement(peripheralID: UUID(), name: "Second", manufacturerData: data2, rssi: -60)
        await Task.yield()
        XCTAssertEqual(viewModel.detections.count, 2)
        // Newest first: second detection should be at index 0
        XCTAssertTrue(viewModel.detections[0].detectedAt >= viewModel.detections[1].detectedAt)
    }

    func testUpdateThreshold_newThresholdApplied() async {
        mockScanner.simulateStateChange(.poweredOn)
        await Task.yield()
        viewModel.toggleScanning()
        await Task.yield()
        viewModel.updateThreshold(-50)
        await Task.yield()
        // Device at -60 is now below new threshold of -50
        mockScanner.simulateTargetDevice(companyID: CompanyID(rawValue: 0x01AB), rssi: -60)
        await Task.yield()
        XCTAssertEqual(viewModel.detections.count, 0)
    }

    func testConfigPassedToScanner() async {
        mockScanner.simulateStateChange(.poweredOn)
        await Task.yield()
        viewModel.toggleScanning()
        await Task.yield()
        XCTAssertEqual(mockScanner.lastConfig, ScanConfig.default)
    }
}
