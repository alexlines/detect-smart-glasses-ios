import Foundation

struct DetectedDevice: Identifiable, Equatable {
    let id: UUID           // generated locally
    let peripheralID: UUID // CBPeripheral.identifier
    let companyID: CompanyID
    let rssi: Int
    let detectedAt: Date
    let name: String?
    // Phase 2: add CLLocationCoordinate2D? here (additive, backward-compatible)
}
