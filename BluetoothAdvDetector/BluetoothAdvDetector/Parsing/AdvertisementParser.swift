import CoreBluetooth

enum AdvertisementParser {
    // Entry point for production code (takes CBAdvertisementData dict)
    static func extractCompanyID(from advertisementData: [String: Any]) -> CompanyID? {
        guard let data = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data else {
            return nil
        }
        return extractCompanyID(fromManufacturerData: data)
    }

    // Entry point for tests (takes raw Data, no BLE dependency)
    static func extractCompanyID(fromManufacturerData data: Data) -> CompanyID? {
        guard data.count >= 2 else { return nil }
        // BLE manufacturer-specific data: bytes[0] = LSB, bytes[1] = MSB (little-endian)
        let rawValue = UInt16(data[0]) | (UInt16(data[1]) << 8)
        return CompanyID(rawValue: rawValue)
    }
}
