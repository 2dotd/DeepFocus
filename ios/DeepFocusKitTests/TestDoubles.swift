@testable import DeepFocusKit
import Foundation

final class SpyBlocker: AppBlocking {
    private(set) var appliedProfiles: [FocusProfile] = []
    private(set) var appliedModes: [BlockMode] = []
    private(set) var clearCount = 0
    /// Names of profiles treated as having no selectable tokens.
    var emptyProfileNames: Set<String> = []

    func canBlock(_ profile: FocusProfile) -> Bool { !emptyProfileNames.contains(profile.name) }
    func applyShields(for profile: FocusProfile, mode: BlockMode) {
        appliedProfiles.append(profile)
        appliedModes.append(mode)
    }
    func clearShields() { clearCount += 1 }
}

final class StubAuthorization: ScreenTimeAuthorizing {
    var isAuthorized: Bool
    init(isAuthorized: Bool = true) { self.isAuthorized = isAuthorized }
}

/// A throwaway UserDefaults suite so each test starts empty.
func makeIsolatedDefaults() -> UserDefaults {
    let suite = "deepfocus.tests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    return defaults
}

final class SpyScheduler: SessionScheduling {
    struct Failure: Error {}

    private(set) var scheduledEnds: [Date] = []
    private(set) var cancelCount = 0
    var shouldFail = false

    func scheduleEnd(at date: Date) throws {
        if shouldFail { throw Failure() }
        scheduledEnds.append(date)
    }

    func cancel() { cancelCount += 1 }
}
