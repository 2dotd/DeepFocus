import DeepFocusKit
import SwiftUI

struct ProfileListView: View {
    @Environment(AppModel.self) private var model
    @State private var editing: FocusProfile?

    var body: some View {
        NavigationStack {
            List {
                if !model.isAuthorized {
                    Section {
                        AuthorizationBanner {
                            Task { await model.requestAuthorization() }
                        }
                    }
                }

                if let active = model.activeProfile {
                    Section {
                        ActiveBanner(profile: active, state: model.activeState) {
                            model.stopBlocking()
                        }
                    }
                }

                Section {
                    ForEach(model.profiles) { profile in
                        NavigationLink {
                            ProfileDetailView(profileID: profile.id)
                        } label: {
                            ProfileRow(
                                profile: profile,
                                isActive: model.activeState?.profileID == profile.id
                            )
                        }
                        .swipeActions(edge: .leading) {
                            Button(model.activeState?.profileID == profile.id ? "Stop" : "Start") {
                                model.toggleManually(profile)
                            }
                            .tint(.indigo)
                        }
                    }
                    .onDelete { offsets in
                        offsets.map { model.profiles[$0] }.forEach(model.delete)
                    }

                    Button {
                        editing = FocusProfile(name: "")
                    } label: {
                        Label("Add Profile", systemImage: "plus.circle.fill")
                            .foregroundStyle(.indigo)
                    }
                } header: {
                    Text("Focus Profiles")
                } footer: {
                    Text("Swipe right on a profile to start or stop it here in the app.")
                }

                Section("Add to Control Center") {
                    SetupSteps()
                }

                Section {
                    NavigationLink("Activity Log") { ActivityLogView() }
                }
            }
            .navigationTitle("DeepFocus")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        editing = FocusProfile(name: "")
                    } label: {
                        Label("New Profile", systemImage: "plus")
                    }
                }
            }
            .refreshable { model.reload() }
            .sheet(item: $editing) { profile in
                ProfileEditorView(profile: profile) { model.save($0) }
            }
        }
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
                Text(summary)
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

    private var summary: String {
        let modePrefix = profile.mode == .allowOnly ? "Allow app from" : "Block app from"
        guard !profile.isEmpty else { return "\(modePrefix) · No apps selected" }
        var parts: [String] = [modePrefix]
        if profile.applicationCount > 0 { parts.append("\(profile.applicationCount) apps") }
        if profile.categoryCount > 0 { parts.append("\(profile.categoryCount) categories") }
        if profile.webDomainCount > 0 { parts.append("\(profile.webDomainCount) websites") }
        return parts.joined(separator: " · ")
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
                Text(state?.mode == .allowOnly ? "Only \(profile.name) allowed" : "\(profile.name) is blocking")
                    .font(.headline)
                if let state {
                    Text(detail(for: state))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button("Stop", action: onStop)
                .buttonStyle(.bordered)
        }
    }

    private func detail(for state: ActiveFocusState) -> String {
        let origin = state.source.label
        if let expiresAt = state.expiresAt {
            return "\(origin) · until \(expiresAt.formatted(date: .omitted, time: .shortened))"
        }
        return "\(origin) · since \(state.activatedAt.formatted(date: .omitted, time: .shortened))"
    }
}

private struct AuthorizationBanner: View {
    let onAllow: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Screen Time access needed", systemImage: "exclamationmark.shield.fill")
                .font(.headline)
                .foregroundStyle(.orange)
            Text("Without it, Focus Filters still run (see Activity Log) but no apps are blocked.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Allow Screen Time Access", action: onAllow)
                .buttonStyle(.borderedProminent)
                .tint(.orange)
        }
        .padding(.vertical, 4)
    }
}

private struct SetupSteps: View {
    private let steps = [
        "Swipe down from the top-right corner to open Control Center.",
        "Tap + (top-left), then Add a Control.",
        "Search for DeepFocus and add DeepFocus Profile.",
        "Pick a profile, mode and how long to block. Add one control per profile.",
        "Tap the control to start blocking; tap again to stop.",
    ]

    var body: some View {
        ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text("\(index + 1)")
                    .font(.caption.bold())
                    .frame(width: 22, height: 22)
                    .background(.indigo.opacity(0.15), in: Circle())
                Text(step).font(.subheadline)
            }
        }
    }
}
