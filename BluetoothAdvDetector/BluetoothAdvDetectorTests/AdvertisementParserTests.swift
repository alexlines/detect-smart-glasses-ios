import XCTest
import CoreBluetooth
@testable import BluetoothAdvDetector

final class AdvertisementParserTests: XCTestCase {

    // MARK: - fromManufacturerData path

    func testAllThreeTargets_0x01AB() {
        let data = Data([0xAB, 0x01])
        XCTAssertEqual(AdvertisementParser.extractCompanyID(fromManufacturerData: data),
                       CompanyID(rawValue: 0x01AB))
    }

    func testAllThreeTargets_0x058E() {
        let data = Data([0x8E, 0x05])
        XCTAssertEqual(AdvertisementParser.extractCompanyID(fromManufacturerData: data),
                       CompanyID(rawValue: 0x058E))
    }

    func testAllThreeTargets_0x0D53() {
        let data = Data([0x53, 0x0D])
        XCTAssertEqual(AdvertisementParser.extractCompanyID(fromManufacturerData: data),
                       CompanyID(rawValue: 0x0D53))
    }

    func testLittleEndianByteOrder() {
        let data = Data([0xAB, 0x01])
        let result = AdvertisementParser.extractCompanyID(fromManufacturerData: data)
        XCTAssertEqual(result, CompanyID(rawValue: 0x01AB))
        XCTAssertNotEqual(result, CompanyID(rawValue: 0xAB01))
    }

    func testPayloadBeyondTwoBytesIgnored() {
        let data = Data([0xAB, 0x01, 0xFF, 0xFF])
        XCTAssertEqual(AdvertisementParser.extractCompanyID(fromManufacturerData: data),
                       CompanyID(rawValue: 0x01AB))
    }

    func testOneByte_returnsNil() {
        let data = Data([0xAB])
        XCTAssertNil(AdvertisementParser.extractCompanyID(fromManufacturerData: data))
    }

    func testEmptyData_returnsNil() {
        XCTAssertNil(AdvertisementParser.extractCompanyID(fromManufacturerData: Data()))
    }

    func testAllZeros() {
        let data = Data([0x00, 0x00])
        XCTAssertEqual(AdvertisementParser.extractCompanyID(fromManufacturerData: data),
                       CompanyID(rawValue: 0x0000))
    }

    func testMaxValue() {
        let data = Data([0xFF, 0xFF])
        XCTAssertEqual(AdvertisementParser.extractCompanyID(fromManufacturerData: data),
                       CompanyID(rawValue: 0xFFFF))
    }

    // MARK: - Dictionary path

    func testDictionaryPath_missingKey() {
        let dict: [String: Any] = [:]
        XCTAssertNil(AdvertisementParser.extractCompanyID(from: dict))
    }

    func testDictionaryPath_wrongType() {
        let dict: [String: Any] = ["kCBAdvDataManufacturerData": "not data"]
        XCTAssertNil(AdvertisementParser.extractCompanyID(from: dict))
    }

    func testDictionaryPath_validData() {
        let dict: [String: Any] = [CBAdvertisementDataManufacturerDataKey: Data([0xAB, 0x01])]
        XCTAssertEqual(AdvertisementParser.extractCompanyID(from: dict),
                       CompanyID(rawValue: 0x01AB))
    }
}
