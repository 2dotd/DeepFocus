import DeepFocusKit

extension ActiveFocusState.Source {
    var label: String {
        switch self {
        case .focusFilter: return "Focus Filter"
        case .controlCenter: return "Control Center"
        case .manual: return "In app"
        case .timer: return "Timer"
        }
    }
}
