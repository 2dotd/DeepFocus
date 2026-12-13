import Foundation
import WidgetKit

/// Control Center control identifiers + refresh helper, shared so the app and
/// the monitor extension can update the control after state changes.
public enum DeepFocusControlKind {
    public static let profile = "com.deepfocus.control.profile"

    /// Asks iOS to re-read every DeepFocus control's on/off state.
    public static func reloadAll() {
        if #available(iOS 18.0, *) {
            ControlCenter.shared.reloadControls(ofKind: profile)
        }
    }
}
