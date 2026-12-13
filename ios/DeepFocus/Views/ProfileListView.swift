import DeepFocusKit
import LocalAuthentication
import SwiftUI

struct ProfileListView: View {
    @Environment(AppModel.self) private var model
    @State private var path: [UUID] = []
    @State private var isCreating = false
    @State private var draftName = ""
    @State private var draftIcon = FocusProfile.defaultIconName
    /// Profile to open once the create sheet has finished dismissing.
    @State private var pendingDetailID: UUID?
    @State private var isSettingsPresented = false

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if let active = model.activeProfile {
                    Section {
                        ActiveBanner(profile: active, state: model.activeState) {
                            model.stopBlocking()
                        }
                    }
                }

                if !model.profiles.isEmpty {
                    QuickStartSection()
                }

                Section {
                    ForEach(model.profiles) { profile in
                        NavigationLink(value: profile.id) {
                            ProfileRow(
                                profile: profile,
                                isActive: model.activeState?.profileID == profile.id
                            )
                        }
                        .swipeActions(edge: .leading) {
                            Button(model.activeState?.profileID == profile.id ? LocalizedStringKey("Stop") : "Start") {
                                model.toggleManually(profile)
                            }
                            .tint(.blue)
                        }
                    }
                    .onDelete { offsets in
                        offsets.map { model.profiles[$0] }.forEach(model.delete)
                    }
                }
            }
            // Keep the last row scrollable above the floating button.
            .contentMargins(.bottom, 88, for: .scrollContent)
            .contentMargins(.top, 8, for: .scrollContent)
            .overlay {
                if model.profiles.isEmpty {
                    EmptyProfilesView(onAdd: startCreating)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                // The empty state has its own Add button; avoid showing two.
                if !model.profiles.isEmpty {
                    AddProfileFloatingButton(action: startCreating)
                        .padding(.trailing, 20)
                        .padding(.bottom, 24)
                }
            }
            // Custom title instead of the system large title, which keeps an
            // empty navigation-bar row above it when there are no bar buttons.
            .safeAreaInset(edge: .top, spacing: 0) {
                HStack {
                    Text("DeepFocus")
                        .font(.largeTitle.bold())
                    Spacer()
                    Button {
                        isSettingsPresented = true
                    } label: {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(.blue)
                    }
                    .accessibilityLabel("Settings")
                }
                .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 4)
                    .background(Color(.systemGroupedBackground))
            }
            .toolbar(.hidden, for: .navigationBar)
            .refreshable { model.reload() }
            .navigationDestination(for: UUID.self) { id in
                ProfileDetailView(profileID: id)
            }
            .sheet(isPresented: $isSettingsPresented) {
                SettingsSheet()
            }
            .sheet(isPresented: $isCreating, onDismiss: openPendingDetail) {
                ProfileInfoBottomSheet(
                    name: $draftName,
                    iconName: $draftIcon,
                    actionTitle: "Next",
                    onDone: createProfile
                )
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
        }
    }

    private func startCreating() {
        draftName = ""
        draftIcon = FocusProfile.defaultIconName
        isCreating = true
    }

    private func createProfile() {
        let name = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let profile = FocusProfile(name: name, iconName: draftIcon)
        model.save(profile)
        pendingDetailID = profile.id
        isCreating = false
    }

    private func openPendingDetail() {
        guard let id = pendingDetailID else { return }
        pendingDetailID = nil
        path.append(id)
    }
}

/// Pick a profile, then confirm with Face ID to start it for its "Block for" time.
private struct QuickStartSection: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    @AppStorage("deepfocus.quickStartProfileID") private var selectedID = ""
    @State private var isAuthenticating = false

    private var biometryIcon: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .touchID: return "touchid"
        case .opticID: return "opticid"
        default: return "faceid"
        }
    }

    /// Falls back to the first profile if the saved one was deleted.
    private var selected: FocusProfile? {
        model.profiles.first { $0.id.uuidString == selectedID } ?? model.profiles.first
    }

    var body: some View {
        Section {
            Picker(selection: Binding(
                get: { selected?.id.uuidString ?? "" },
                set: { selectedID = $0 }
            )) {
                ForEach(model.profiles) { profile in
                    Label(profile.name, systemImage: profile.iconName).tag(profile.id.uuidString)
                }
            } label: {
                Text("Profile")
            }
            .pickerStyle(.menu)
            .tint(.blue)

            if let selected {
                LabeledContent("Block for") {
                    blockDurationText(selected.blockDuration, locale: locale)
                }

                let isActive = model.activeState?.profileID == selected.id
                Button {
                    start(selected)
                } label: {
                    Label(isActive ? LocalizedStringKey("Blocking") : "Start with Face ID",
                          systemImage: isActive ? "checkmark.circle.fill" : biometryIcon)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(.blue)
                .disabled(isActive || isAuthenticating)
                .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
            }
        } header: {
            Text("Quick Start")
        }
    }

    private func start(_ profile: FocusProfile) {
        var reason = LocalizedStringResource("Start \(profile.name)")
        reason.locale = locale
        isAuthenticating = true
        Task {
            await model.startWithFaceID(profile, reason: String(localized: reason))
            isAuthenticating = false
        }
    }
}

/// Shown when there are no profiles yet.
private struct EmptyProfilesView: View {
    let onAdd: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("No Profiles Yet", systemImage: "moon.zzz")
        } description: {
            Text("Create a profile to choose which apps to block when you need to focus.")
        } actions: {
            Button(action: onAdd) {
                Label("Add Profile", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
        }
        // Match the header and list background instead of plain white.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
}

/// Circular "+" button floating above the list, bottom-right.
private struct AddProfileFloatingButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .background(Color.blue.gradient, in: Circle())
                .shadow(color: .blue.opacity(0.35), radius: 10, y: 5)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add Profile")
    }
}

private struct ProfileRow: View {
    let profile: FocusProfile
    let isActive: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: profile.iconName)
                .font(.title3)
                .foregroundStyle(.blue)
                .frame(width: 36, height: 36)
                .background(.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            Text(profile.name)
            Spacer()
            if isActive {
                Text("Blocking")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.blue, in: Capsule())
                    .foregroundStyle(.white)
            }
        }
        .contentShape(Rectangle())
    }

}

private struct ActiveBanner: View {
    let profile: FocusProfile
    let state: ActiveFocusState?
    let onStop: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: profile.iconName)
                .font(.title2)
                .foregroundStyle(.blue)
            VStack(alignment: .leading, spacing: 2) {
                Text(state?.mode == .allowOnly ? LocalizedStringKey("Only \(profile.name) allowed") : "\(profile.name) is blocking")
                if let state {
                    detail(for: state)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button("Stop", action: onStop)
                .buttonStyle(.bordered)
        }
    }

    private func detail(for state: ActiveFocusState) -> Text {
        let origin = Text(state.source.label)
        if let expiresAt = state.expiresAt {
            return Text("\(origin) · \(Text("until \(expiresAt.formatted(date: .omitted, time: .shortened))"))")
        }
        return Text("\(origin) · \(Text("since \(state.activatedAt.formatted(date: .omitted, time: .shortened))"))")
    }
}
