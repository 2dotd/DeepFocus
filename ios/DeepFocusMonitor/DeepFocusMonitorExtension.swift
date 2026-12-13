import DeepFocusKit
import DeviceActivity
import Foundation

/// Woken by iOS when a timed session's DeviceActivity interval ends,
/// so apps are unblocked on time even if DeepFocus isn't running.
final class DeepFocusMonitorExtension: DeviceActivityMonitor {
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        guard activity == .deepFocusSession else { return }
        // Tolerance covers callbacks delivered a little before the stored end time.
        if (try? FocusManager.live().expireIfNeeded(tolerance: 60)) == true {
            DeepFocusControlKind.reloadAll()
        }
    }
}
