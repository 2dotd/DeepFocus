import SwiftUI

@main
struct DeepFocusApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(AppLanguage.storageKey) private var language = AppLanguage.system
    @AppStorage(AppAppearance.storageKey) private var appearance = AppAppearance.system

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                // Switches the UI language live, without restarting the app.
                .environment(\.locale, language.locale)
                .preferredColorScheme(appearance.colorScheme)
                .onChange(of: scenePhase) { _, phase in
                    // Focus changes and permission revocation happen outside the app.
                    if phase == .active { model.reload() }
                }
        }
    }
}
