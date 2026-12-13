import DeviceActivity
import Foundation

/// Schedules the automatic end of a timed blocking session.
public protocol SessionScheduling: AnyObject {
    func scheduleEnd(at date: Date) throws
    func cancel()
}

extension DeviceActivityName {
    /// The single activity DeepFocus monitors for timed sessions.
    public static let deepFocusSession = Self("com.deepfocus.session")
}

/// Uses DeviceActivity so iOS wakes the DeepFocusMonitor extension at the end
/// time, even if the app isn't running. iOS requires intervals of at least
/// 15 minutes.
public final class DeviceActivitySessionScheduler: SessionScheduling {
    public static let minimumDuration: TimeInterval = 15 * 60

    private let center: DeviceActivityCenter
    private let calendar: Calendar

    public init(center: DeviceActivityCenter = DeviceActivityCenter(), calendar: Calendar = .current) {
        self.center = center
        self.calendar = calendar
    }

    public func scheduleEnd(at date: Date) throws {
        center.stopMonitoring([.deepFocusSession])
        let components: Set<Calendar.Component> = [.hour, .minute, .second]
        let schedule = DeviceActivitySchedule(
            intervalStart: calendar.dateComponents(components, from: Date()),
            intervalEnd: calendar.dateComponents(components, from: date),
            repeats: false
        )
        try center.startMonitoring(.deepFocusSession, during: schedule)
    }

    public func cancel() {
        center.stopMonitoring([.deepFocusSession])
    }
}
