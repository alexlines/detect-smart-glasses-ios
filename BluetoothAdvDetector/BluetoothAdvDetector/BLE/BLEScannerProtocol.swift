protocol BLEScannerProtocol: AnyObject {
    var delegate: BLEScannerDelegate? { get set }
    var isScanning: Bool { get }
    func startScanning(config: ScanConfig)
    func stopScanning()
}
