import XCTest
@testable import BluetoothAdvDetector

final class DetectionEngineTests: XCTestCase {
    private let defaultConfig = ScanConfig.default

    func testMatchAboveThreshold() {
        let result = DetectionEngine.evaluate(companyID: CompanyID(rawValue: 0x01AB), rssi: -60, config: defaultConfig)
        XCTAssertEqual(result, .match(companyID: CompanyID(rawValue: 0x01AB), rssi: -60))
    }

    func testMatchExactThreshold() {
        // >= comparison: at exactly threshold should match
        let result = DetectionEngine.evaluate(companyID: CompanyID(rawValue: 0x01AB), rssi: -75, config: defaultConfig)
        XCTAssertEqual(result, .match(companyID: CompanyID(rawValue: 0x01AB), rssi: -75))
    }

    func testBelowThreshold() {
        let result = DetectionEngine.evaluate(companyID: CompanyID(rawValue: 0x01AB), rssi: -76, config: defaultConfig)
        XCTAssertEqual(result, .belowThreshold(companyID: CompanyID(rawValue: 0x01AB), rssi: -76, threshold: -75))
    }

    func testFarBelowThreshold() {
        let result = DetectionEngine.evaluate(companyID: CompanyID(rawValue: 0x01AB), rssi: -95, config: defaultConfig)
        XCTAssertEqual(result, .belowThreshold(companyID: CompanyID(rawValue: 0x01AB), rssi: -95, threshold: -75))
    }

    func testBelowThreshold_valuesPreserved() {
        let result = DetectionEngine.evaluate(companyID: CompanyID(rawValue: 0x058E), rssi: -80, config: defaultConfig)
        XCTAssertEqual(result, .belowThreshold(companyID: CompanyID(rawValue: 0x058E), rssi: -80, threshold: -75))
    }

    func testUnknownCompanyID() {
        let result = DetectionEngine.evaluate(companyID: CompanyID(rawValue: 0xDEAD), rssi: -60, config: defaultConfig)
        XCTAssertEqual(result, .unknownCompanyID(companyID: CompanyID(rawValue: 0xDEAD)))
    }

    func testNilCompanyID() {
        let result = DetectionEngine.evaluate(companyID: nil, rssi: -60, config: defaultConfig)
        XCTAssertEqual(result, .noCompanyID)
    }

    func testAllThreeTargetIDs() {
        let targets: [UInt16] = [0x01AB, 0x058E, 0x0D53]
        for raw in targets {
            let cid = CompanyID(rawValue: raw)
            let result = DetectionEngine.evaluate(companyID: cid, rssi: -60, config: defaultConfig)
            XCTAssertEqual(result, .match(companyID: cid, rssi: -60), "Expected match for \(cid)")
        }
    }

    func testCustomTargetSet() {
        let customConfig = ScanConfig(
            rssiThreshold: -75,
            targetCompanyIDs: [CompanyID(rawValue: 0xDEAD)],
            allowDuplicates: false
        )
        let result = DetectionEngine.evaluate(companyID: CompanyID(rawValue: 0xDEAD), rssi: -60, config: customConfig)
        XCTAssertEqual(result, .match(companyID: CompanyID(rawValue: 0xDEAD), rssi: -60))
    }
}
