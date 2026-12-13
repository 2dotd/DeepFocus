import Foundation

/// Resolves the App Group shared by the app and its extensions.
/// The identifier is injected via the `DeepFocusAppGroup` Info.plist key
/// (set from the `APP_GROUP_ID` build setting in project.yml).
public enum AppGroup {
    public static let fallbackIdentifier = "group.com.votiendat.deepfocus"

    public static var identifier: String {
        (Bundle.main.object(forInfoDictionaryKey: "DeepFocusAppGroup") as? String)
            .flatMap { $0.isEmpty ? nil : $0 } ?? fallbackIdentifier
    }

    public static var defaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }
}
