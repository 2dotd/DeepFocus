import Foundation

public enum FocusManagerError: LocalizedError, Equatable {
    case notAuthorized
    case profileNotFound(UUID)
    case emptySelection(profileName: String)

    public var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Screen Time access is not granted. Open DeepFocus to allow it."
        case .profileNotFound:
            return "The selected Focus profile no longer exists."
        case .emptySelection(let name):
            return "Profile \"\(name)\" has no apps selected."
        }
    }
}

/// Coordinates Focus changes: reads the profile, applies or removes shields,
/// schedules the automatic unblock for timed sessions, and records the
/// active state + a diagnostic event.
public final class FocusManager {
    private let repository: FocusProfileRepository
    private let blocker: AppBlocking
    private let authorization: ScreenTimeAuthorizing
    private let scheduler: SessionScheduling
    private let now: () -> Date

    public init(
        repository: FocusProfileRepository,
        blocker: AppBlocking,
        authorization: ScreenTimeAuthorizing,
        scheduler: SessionScheduling,
        now: @escaping () -> Date = Date.init
    ) {
        self.repository = repository
        self.blocker = blocker
        self.authorization = authorization
        self.scheduler = scheduler
        self.now = now
    }

    public static func live() -> FocusManager {
        FocusManager(
            repository: UserDefaultsFocusProfileRepository(),
            blocker: ManagedSettingsAppBlocker(),
            authorization: ScreenTimeAuthorization(),
            scheduler: DeviceActivitySessionScheduler()
        )
    }

    /// Entry point for the Control Center toggle.
    ///
    /// Turning a profile on replaces whatever is currently blocking. Turning it
    /// off only lifts restrictions if that profile is the one being enforced,
    /// so a stale control can't cancel another profile's session.
    ///
    /// - Parameter duration: how long to block; `nil` = until turned off.
    public func setEnabled(
        _ isEnabled: Bool,
        profileID: UUID,
        mode: BlockMode,
        duration: TimeInterval? = nil,
        source: ActiveFocusState.Source
    ) throws {
        if isEnabled {
            try activate(profileID: profileID, mode: mode, duration: duration, source: source)
        } else if try repository.activeState()?.profileID == profileID {
            try deactivate(source: source)
        }
    }

    @discardableResult
    public func activate(
        profileID: UUID,
        mode: BlockMode = .block,
        duration: TimeInterval? = nil,
        source: ActiveFocusState.Source
    ) throws -> FocusProfile {
        try apply(
            profileID: profileID,
            mode: mode,
            expiresAt: duration.map { now().addingTimeInterval($0) },
            source: source
        )
    }

    public func deactivate(source: ActiveFocusState.Source) throws {
        let previous = try? repository.activeState()
        scheduler.cancel()
        blocker.clearShields()
        try repository.setActiveState(nil)
        let name = previous.flatMap { try? repository.get(id: $0.profileID) }?.name
        record(.shieldsCleared, source: source, profileName: name)
    }

    /// Lifts a timed session whose end time has passed.
    ///
    /// Called by the DeviceActivity monitor when the interval ends, and by the
    /// app on foreground as a fallback. `tolerance` absorbs callbacks that
    /// arrive slightly before the stored end time.
    @discardableResult
    public func expireIfNeeded(tolerance: TimeInterval = 0) throws -> Bool {
        guard let expiresAt = try repository.activeState()?.expiresAt,
              expiresAt <= now().addingTimeInterval(tolerance)
        else { return false }
        try deactivate(source: .timer)
        return true
    }

    /// Re-applies shields after the active profile is edited, keeping its end time.
    public func refreshIfActive(profileID: UUID) throws {
        guard let state = try repository.activeState(), state.profileID == profileID else { return }
        if try expireIfNeeded() { return }
        try apply(profileID: profileID, mode: state.mode, expiresAt: state.expiresAt, source: state.source)
    }

    /// Removes a profile, lifting its restrictions first if it is enforced.
    public func deleteProfile(id: UUID) throws {
        if try repository.activeState()?.profileID == id {
            try deactivate(source: .manual)
        }
        try repository.delete(id: id)
    }

    // MARK: Private

    @discardableResult
    private func apply(
        profileID: UUID,
        mode: BlockMode,
        expiresAt: Date?,
        source: ActiveFocusState.Source
    ) throws -> FocusProfile {
        do {
            guard authorization.isAuthorized else { throw FocusManagerError.notAuthorized }
            guard let profile = try repository.get(id: profileID) else {
                throw FocusManagerError.profileNotFound(profileID)
            }
            guard blocker.canBlock(profile) else {
                throw FocusManagerError.emptySelection(profileName: profile.name)
            }

            blocker.applyShields(for: profile, mode: mode)
            try repository.setActiveState(
                ActiveFocusState(
                    profileID: profile.id,
                    activatedAt: now(),
                    source: source,
                    mode: mode,
                    expiresAt: expiresAt
                )
            )

            var notes: [String] = []
            if mode == .allowOnly { notes.append("Allow only: everything else is blocked") }
            if let expiresAt {
                do {
                    try scheduler.scheduleEnd(at: expiresAt)
                    notes.append("Auto-unblocks at \(expiresAt.formatted(date: .omitted, time: .shortened))")
                } catch {
                    // Shields stay on; the app's foreground check is the fallback.
                    notes.append("Couldn't schedule auto-unblock: \(error.localizedDescription)")
                }
            } else {
                scheduler.cancel()
            }

            record(
                .shieldsApplied,
                source: source,
                profileName: profile.name,
                message: notes.isEmpty ? nil : notes.joined(separator: " · ")
            )
            return profile
        } catch {
            // Never leave a previous Focus's shields in place when switching fails.
            scheduler.cancel()
            blocker.clearShields()
            try? repository.setActiveState(nil)
            record(.failed, source: source, message: error.localizedDescription)
            throw error
        }
    }

    private func record(
        _ kind: FocusEvent.Kind,
        source: ActiveFocusState.Source,
        profileName: String? = nil,
        message: String? = nil
    ) {
        try? repository.appendEvent(
            FocusEvent(date: now(), kind: kind, source: source, profileName: profileName, message: message)
        )
    }
}
