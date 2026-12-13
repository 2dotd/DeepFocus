import FamilyControls
import Foundation
import ManagedSettings

/// Applies and removes app restrictions.
public protocol AppBlocking: AnyObject {
    /// Whether the profile contains anything this blocker can restrict.
    func canBlock(_ profile: FocusProfile) -> Bool
    func applyShields(for profile: FocusProfile, mode: BlockMode)
    func clearShields()
}

extension ManagedSettingsStore.Name {
    /// One named store owned by DeepFocus, so clearing it never touches
    /// restrictions set by other features or apps.
    public static let deepFocus = Self("com.deepfocus.focus")
}

/// ManagedSettings-backed blocker. Settings persist across app launches and
/// reboots until cleared, so the app does not need to stay running.
public final class ManagedSettingsAppBlocker: AppBlocking {
    private let store: ManagedSettingsStore

    public init(store: ManagedSettingsStore = ManagedSettingsStore(named: .deepFocus)) {
        self.store = store
    }

    public func canBlock(_ profile: FocusProfile) -> Bool {
        !profile.isEmpty
    }

    public func applyShields(for profile: FocusProfile, mode: BlockMode) {
        switch mode {
        case .block: applyBlockList(profile.selection)
        case .allowOnly: applyAllowList(profile.selection)
        }
    }

    /// Shields every app and website except the selected ones.
    /// Selected categories can't be exempted (`.all(except:)` takes app/web tokens),
    /// so only individually picked apps and sites stay usable.
    private func applyAllowList(_ selection: FamilyActivitySelection) {
        store.shield.applications = nil
        store.shield.webDomains = nil
        store.shield.applicationCategories = .all(except: selection.applicationTokens)
        store.shield.webDomainCategories = .all(except: selection.webDomainTokens)
    }

    private func applyBlockList(_ selection: FamilyActivitySelection) {
        store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil
            : .specific(selection.categoryTokens)
        store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
        store.shield.webDomainCategories = selection.categoryTokens.isEmpty
            ? nil
            : .specific(selection.categoryTokens)
    }

    public func clearShields() {
        store.clearAllSettings()
    }
}
