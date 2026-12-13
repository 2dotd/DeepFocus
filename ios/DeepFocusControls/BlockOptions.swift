import AppIntents
import DeepFocusKit
import Foundation

/// "Block apps from" / "Allow apps only from".
enum BlockModeOption: String, AppEnum {
    case block
    case allowOnly

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Mode"
    static let caseDisplayRepresentations: [BlockModeOption: DisplayRepresentation] = [
        .block: DisplayRepresentation(
            title: "Block apps from",
            subtitle: "Only the apps in the profile are blocked",
            image: .init(systemName: "hand.raised.fill")
        ),
        .allowOnly: DisplayRepresentation(
            title: "Allow apps only from",
            subtitle: "Every other app is blocked",
            image: .init(systemName: "checkmark.shield.fill")
        ),
    ]

    var blockMode: BlockMode {
        switch self {
        case .block: return .block
        case .allowOnly: return .allowOnly
        }
    }
}

/// "Block for". iOS's DeviceActivity needs ≥ 15 min, so that's the shortest.
enum BlockDurationOption: String, AppEnum {
    /// Use the "Block for" set on the profile in the app.
    case profileSetting
    case untilTurnedOff
    case minutes15
    case minutes30
    case minutes45
    case hour1
    case hours2
    case hours3
    case hours4

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Duration"
    static let caseDisplayRepresentations: [BlockDurationOption: DisplayRepresentation] = [
        .profileSetting: "Profile setting",
        .untilTurnedOff: "Until turned off",
        .minutes15: "15 minutes",
        .minutes30: "30 minutes",
        .minutes45: "45 minutes",
        .hour1: "1 hour",
        .hours2: "2 hours",
        .hours3: "3 hours",
        .hours4: "4 hours",
    ]

    /// `nil` = block until the user turns the control off.
    /// For `.profileSetting`, pass the profile's own duration.
    func interval(profileDuration: TimeInterval?) -> TimeInterval? {
        switch self {
        case .profileSetting: return profileDuration
        case .untilTurnedOff: return nil
        case .minutes15: return 15 * 60
        case .minutes30: return 30 * 60
        case .minutes45: return 45 * 60
        case .hour1: return 60 * 60
        case .hours2: return 2 * 60 * 60
        case .hours3: return 3 * 60 * 60
        case .hours4: return 4 * 60 * 60
        }
    }
}
