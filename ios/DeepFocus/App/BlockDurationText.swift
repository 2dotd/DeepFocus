import SwiftUI

/// "Until turned off", "30 minutes", "2 hours" in the app's language.
func blockDurationText(_ duration: TimeInterval?, locale: Locale) -> Text {
    guard let duration else { return Text("Until turned off") }
    let style = Duration.UnitsFormatStyle(allowedUnits: [.hours, .minutes], width: .wide).locale(locale)
    return Text(Duration.seconds(duration).formatted(style))
}
