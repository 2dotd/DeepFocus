import SwiftUI

@main
struct DeepFocusApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .onChange(of: scenePhase) { _, phase in
                    // Focus changes and permission revocation happen outside the app.
                    if phase == .active { model.reload() }
                }
        }
    }
}
