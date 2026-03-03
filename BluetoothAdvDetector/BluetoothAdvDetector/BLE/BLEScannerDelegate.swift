import Foundation

protocol BLEScannerDelegate: AnyObject {
    func scanner(_ scanner: BLEScannerProtocol, didUpdateState state: BLEScannerState)
    func scanner(_ scanner: BLEScannerProtocol, didReceiveAdvertisement advertisement: RawAdvertisement)
}

enum BLEScannerState: Equatable {
    case unknown
    case resetting
    case unsupported
    case unauthorized
    case poweredOff
    case poweredOn
}

struct RawAdvertisement {
    let peripheralID: UUID
    let peripheralName: String?
    let manufacturerData: Data?   // nil if CBAdvertisementDataManufacturerDataKey absent
    let rssi: Int
}
