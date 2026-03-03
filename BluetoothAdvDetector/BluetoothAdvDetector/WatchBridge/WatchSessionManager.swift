protocol WatchSessionManaging: AnyObject {
    func sendDetection(_ device: DetectedDevice)
}

// Phase 1: no-op stub. Phase 2: replace body with WCSession.default.sendMessage(...)
final class WatchSessionManager: WatchSessionManaging {
    func sendDetection(_ device: DetectedDevice) {
        // No-op in Phase 1
    }
}
