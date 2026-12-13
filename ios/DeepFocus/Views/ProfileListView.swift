import DeepFocusKit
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
                            .tint(.indigo)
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
            .overlay(alignment: .bottomTrailing) {
                AddProfileFloatingButton(action: startCreating)
                    .padding(.trailing, 20)
                    .padding(.bottom, 24)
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
                            .foregroundStyle(.indigo)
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

/// Circular "+" button floating above the list, bottom-right.
private struct AddProfileFloatingButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .background(Color.indigo.gradient, in: Circle())
                .shadow(color: .indigo.opacity(0.35), radius: 10, y: 5)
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
                .foregroundStyle(.indigo)
                .frame(width: 36, height: 36)
                .background(.indigo.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(profile.name).font(.headline)
                summary
                    .font(.subheadline)
                    .foregroundStyle(profile.isEmpty ? .orange : .secondary)
            }
            Spacer()
            if isActive {
                Text("Blocking")
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.indigo, in: Capsule())
                    .foregroundStyle(.white)
            }
        }
        .contentShape(Rectangle())
    }

    /// "Block app from · 3 apps · 1 websites", built from localizable parts.
    private var summary: Text {
        var parts: [Text] = [Text(profile.mode == .allowOnly ? LocalizedStringKey("Allow app from") : "Block app from")]
        if profile.isEmpty { parts.append(Text("No apps selected")) }
        if profile.applicationCount > 0 { parts.append(Text("\(profile.applicationCount) apps")) }
        if profile.categoryCount > 0 { parts.append(Text("\(profile.categoryCount) categories")) }
        if profile.webDomainCount > 0 { parts.append(Text("\(profile.webDomainCount) websites")) }
        return parts.dropFirst().reduce(parts[0]) { Text("\($0) · \($1)") }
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
                .foregroundStyle(.indigo)
            VStack(alignment: .leading, spacing: 2) {
                Text(state?.mode == .allowOnly ? LocalizedStringKey("Only \(profile.name) allowed") : "\(profile.name) is blocking")
                    .font(.headline)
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
