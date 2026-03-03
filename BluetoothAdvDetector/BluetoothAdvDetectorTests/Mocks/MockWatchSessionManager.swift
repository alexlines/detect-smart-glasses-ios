@testable import BluetoothAdvDetector

final class MockWatchSessionManager: WatchSessionManaging {
    private(set) var sendDetectionCallCount = 0
    private(set) var lastDevice: DetectedDevice?

    func sendDetection(_ device: DetectedDevice) {
        sendDetectionCallCount += 1
        lastDevice = device
    }
}
