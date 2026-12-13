import SwiftUI

/// Per-profile switches, opened from "Options" in the profile detail page.
struct ProfileOptionsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var showOnLockScreen: Bool
    @Binding var hidesNotificationBadges: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $showOnLockScreen) {
                        Label("Show on Lock Screen", systemImage: "lock.iphone")
                    }
                } footer: {
                    Text("While this profile is blocking, a card on the Lock Screen shows which profile is on and how much time is left, so you can check it without unlocking your iPhone.")
                }

                Section {
                    Toggle(isOn: $hidesNotificationBadges) {
                        Label("Hide notification badges", systemImage: "app.badge")
                    }
                } footer: {
                    Text("While this profile is blocking, the red badge counts on app icons are hidden, so unread numbers don't pull you back into distracting apps.")
                }
            }
            .tint(.indigo)
            .navigationTitle("Options")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}
