import DeepFocusKit
import SwiftUI

extension ActiveFocusState.Source {
    var label: LocalizedStringKey {
        switch self {
        case .focusFilter: return "Focus Filter"
        case .controlCenter: return "Control Center"
        case .manual: return "In app"
        case .timer: return "Timer"
        }
    }
}
