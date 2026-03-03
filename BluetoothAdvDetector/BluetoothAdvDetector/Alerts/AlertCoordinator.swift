import UIKit
import UserNotifications

protocol AlertCoordinatorProtocol: AnyObject {
    func triggerAlert(for device: DetectedDevice)
    func requestNotificationAuthorization()
}

final class AlertCoordinator: NSObject, AlertCoordinatorProtocol {
    func requestNotificationAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    func triggerAlert(for device: DetectedDevice) {
        // 1. Haptic feedback
        UINotificationFeedbackGenerator().notificationOccurred(.warning)

        // 2. Local notification
        let content = UNMutableNotificationContent()
        content.title = "Smart glasses detected"
        content.body = "Company ID \(device.companyID) detected nearby (RSSI \(device.rssi) dBm)"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: device.id.uuidString,
            content: content,
            trigger: nil  // deliver immediately
        )
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
