import DeepFocusKit
import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Customises the screen shown when the user opens a restricted app or site.
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        makeConfiguration(target: application.localizedDisplayName)
    }

    override func configuration(
        shielding application: Application,
        in category: ActivityCategory
    ) -> ShieldConfiguration {
        makeConfiguration(target: application.localizedDisplayName)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        makeConfiguration(target: webDomain.domain)
    }

    override func configuration(
        shielding webDomain: WebDomain,
        in category: ActivityCategory
    ) -> ShieldConfiguration {
        makeConfiguration(target: webDomain.domain)
    }

    private func makeConfiguration(target: String?) -> ShieldConfiguration {
        let subject = target ?? "This app"
        let subtitle: String
        if let profileName = activeProfileName() {
            subtitle = "\(subject) is blocked by your \(profileName) profile. Stay in the zone."
        } else {
            subtitle = "\(subject) is blocked while DeepFocus is on."
        }

        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterial,
            backgroundColor: .systemIndigo.withAlphaComponent(0.15),
            icon: UIImage(systemName: "moon.fill"),
            title: ShieldConfiguration.Label(text: "Stay focused", color: .label),
            subtitle: ShieldConfiguration.Label(text: subtitle, color: .secondaryLabel),
            primaryButtonLabel: ShieldConfiguration.Label(text: "Close", color: .white),
            primaryButtonBackgroundColor: .systemIndigo
        )
    }

    private func activeProfileName() -> String? {
        let repository = UserDefaultsFocusProfileRepository()
        guard let state = try? repository.activeState() else { return nil }
        return (try? repository.get(id: state.profileID))?.name
    }
}
