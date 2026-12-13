import DeepFocusKit
import FamilyControls
import Foundation
import LocalAuthentication
import Observation

@MainActor
@Observable
final class AppModel {
    private(set) var authorizationStatus: AuthorizationStatus
    private(set) var profiles: [FocusProfile] = []
    private(set) var activeState: ActiveFocusState?
    private(set) var events: [FocusEvent] = []
    var errorMessage: String?

    private let repository: FocusProfileRepository
    private let authorization: ScreenTimeAuthorization
    private let manager: FocusManager

    init(
        repository: FocusProfileRepository = UserDefaultsFocusProfileRepository(),
        authorization: ScreenTimeAuthorization = ScreenTimeAuthorization()
    ) {
        self.repository = repository
        self.authorization = authorization
        self.manager = FocusManager(
            repository: repository,
            blocker: ManagedSettingsAppBlocker(),
            authorization: authorization,
            scheduler: DeviceActivitySessionScheduler()
        )
        self.authorizationStatus = authorization.status
        perform { try repository.seedDefaultProfilesIfNeeded() }
        reload()
    }

    var isAuthorized: Bool { authorizationStatus == .approved }

    var activeProfile: FocusProfile? {
        guard let activeState else { return nil }
        return profiles.first { $0.id == activeState.profileID }
    }

    func reload() {
        authorizationStatus = authorization.status
        perform {
            // Fallback in case the monitor extension didn't run at the end time.
            try manager.expireIfNeeded()
            profiles = try repository.list(filter: .all)
            activeState = try repository.activeState()
            events = try repository.events(limit: 20)
        }
    }

    /// Reloads app state and tells Control Center to refresh its toggles.
    private func didChangeBlocking() {
        reload()
        DeepFocusControlKind.reloadAll()
    }

    func requestAuthorization() async {
        do {
            try await authorization.request()
        } catch {
            errorMessage = error.localizedDescription
        }
        reload()
    }

    func save(_ profile: FocusProfile) {
        var profile = profile
        profile.updatedAt = Date()
        perform {
            try repository.save(profile)
            try manager.refreshIfActive(profileID: profile.id)
        }
        didChangeBlocking()
    }

    func delete(_ profile: FocusProfile) {
        perform { try manager.deleteProfile(id: profile.id) }
        didChangeBlocking()
    }

    /// Start/stop a profile from inside the app.
    func toggleManually(_ profile: FocusProfile) {
        perform {
            if activeState?.profileID == profile.id {
                try manager.deactivate(source: .manual)
            } else {
                try manager.activate(
                    profileID: profile.id,
                    mode: profile.mode,
                    duration: profile.blockDuration,
                    source: .manual
                )
            }
        }
        didChangeBlocking()
    }

    /// Asks for Face ID (falling back to the passcode), then starts the
    /// profile for its "Block for" duration. Cancelling does nothing.
    func startWithFaceID(_ profile: FocusProfile, reason: String) async {
        let context = LAContext()
        do {
            try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
        } catch let error as LAError where [.userCancel, .appCancel, .systemCancel].contains(error.code) {
            return
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        perform {
            try manager.activate(
                profileID: profile.id,
                mode: profile.mode,
                duration: profile.blockDuration,
                source: .manual
            )
        }
        didChangeBlocking()
    }

    func stopBlocking() {
        perform { try manager.deactivate(source: .manual) }
        didChangeBlocking()
    }

    private func perform(_ body: () throws -> Void) {
        do {
            try body()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
