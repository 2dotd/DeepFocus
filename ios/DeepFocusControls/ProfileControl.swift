import AppIntents
import DeepFocusKit
import SwiftUI
import WidgetKit

/// What the user picks when adding the control to Control Center.
struct ProfileControlConfiguration: ControlConfigurationIntent {
    static let title: LocalizedStringResource = "DeepFocus Profile"

    @Parameter(title: "Profile")
    var profile: FocusProfileEntity?

    @Parameter(title: "Mode", default: .block)
    var mode: BlockModeOption

    @Parameter(title: "Block for", default: .profileSetting)
    var duration: BlockDurationOption
}

/// Runs when the control is tapped. iOS passes the new on/off value.
struct ToggleProfileIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Toggle DeepFocus Profile"

    @Parameter(title: "Profile")
    var profile: FocusProfileEntity?

    @Parameter(title: "Mode", default: .block)
    var mode: BlockModeOption

    @Parameter(title: "Block for", default: .profileSetting)
    var duration: BlockDurationOption

    @Parameter(title: "Blocking")
    var value: Bool

    init() {}

    init(configuration: ProfileControlConfiguration) {
        profile = configuration.profile
        mode = configuration.mode
        duration = configuration.duration
    }

    func perform() async throws -> some IntentResult {
        guard let profile else { return .result() }
        let stored = try UserDefaultsFocusProfileRepository().get(id: profile.id)
        try FocusManager.live().setEnabled(
            value,
            profileID: profile.id,
            mode: mode.blockMode,
            duration: duration.interval(profileDuration: stored?.blockDuration),
            source: .controlCenter
        )
        return .result()
    }
}

struct ProfileControlValue {
    var isOn: Bool
    var name: String
    var detail: String?
    var configuration: ProfileControlConfiguration
}

struct ProfileControlProvider: AppIntentControlValueProvider {
    func previewValue(configuration: ProfileControlConfiguration) -> ProfileControlValue {
        ProfileControlValue(
            isOn: false,
            name: configuration.profile?.name ?? "DeepFocus",
            configuration: configuration
        )
    }

    func currentValue(configuration: ProfileControlConfiguration) async throws -> ProfileControlValue {
        let repository = UserDefaultsFocusProfileRepository()
        let state = try repository.activeState()
        let isOn = configuration.profile.map { $0.id == state?.profileID } ?? false
        let detail = isOn
            ? state?.expiresAt.map { "Until \($0.formatted(date: .omitted, time: .shortened))" } ?? "Blocking"
            : nil
        return ProfileControlValue(
            isOn: isOn,
            name: configuration.profile?.name ?? "Choose profile",
            detail: detail,
            configuration: configuration
        )
    }
}

struct ProfileControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        AppIntentControlConfiguration(
            kind: DeepFocusControlKind.profile,
            provider: ProfileControlProvider()
        ) { value in
            ControlWidgetToggle(
                isOn: value.isOn,
                action: ToggleProfileIntent(configuration: value.configuration)
            ) {
                Text(value.name)
            } valueLabel: { isOn in
                Label(
                    isOn ? (value.detail ?? "Blocking") : "Off",
                    systemImage: value.configuration.mode == .allowOnly
                        ? (isOn ? "checkmark.shield.fill" : "checkmark.shield")
                        : (isOn ? "moon.fill" : "moon")
                )
            }
            .tint(.indigo)
        }
        .displayName("DeepFocus Profile")
        .description("Start or stop blocking the apps in a DeepFocus profile.")
        .promptsForUserConfiguration()
    }
}

@main
struct DeepFocusControlsBundle: WidgetBundle {
    var body: some Widget {
        ProfileControl()
    }
}
