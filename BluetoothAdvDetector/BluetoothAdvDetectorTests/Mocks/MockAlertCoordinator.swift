@testable import BluetoothAdvDetector

final class MockAlertCoordinator: AlertCoordinatorProtocol {
    private(set) var triggerCallCount = 0
    private(set) var lastDevice: DetectedDevice?
    private(set) var authorizationRequestCount = 0

    func triggerAlert(for device: DetectedDevice) {
        triggerCallCount += 1
        lastDevice = device
    }

    func requestNotificationAuthorization() {
        authorizationRequestCount += 1
    }
}
