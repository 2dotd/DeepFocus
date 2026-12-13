import FamilyControls
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    /// Lets the user explore (and validate Focus Filters) before granting access.
    @AppStorage("deepfocus.skippedOnboarding") private var skippedOnboarding = false

    var body: some View {
        @Bindable var model = model

        Group {
            if model.isAuthorized || skippedOnboarding {
                ProfileListView()
            } else {
                AuthorizationView { skippedOnboarding = true }
            }
        }
        .alert(
            "Something went wrong",
            isPresented: Binding(
                get: { model.errorMessage != nil },
                set: { if !$0 { model.errorMessage = nil } }
            ),
            presenting: model.errorMessage
        ) { _ in
            Button("OK", role: .cancel) {}
        } message: { message in
            Text(message)
        }
    }
}
