import DeepFocusKit
import FamilyControls
import ManagedSettings
import SwiftUI

struct ProfileDetailView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let profileID: UUID

    @State private var isEditingInfo = false
    @State private var isChoosingApps = false
    @State private var isDeleteConfirmPresented = false
    @State private var draftName = ""
    @State private var draftIcon = FocusProfile.defaultIconName

    private var profile: FocusProfile? {
        model.profiles.first { $0.id == profileID }
    }

    var body: some View {
        Group {
            if let profile {
                ScrollView {
                    VStack(spacing: 24) {
                        VStack(spacing: 12) {
                            Image(systemName: profile.iconName)
                                .font(.system(size: 40, weight: .semibold))
                                .foregroundStyle(.indigo)
                                .frame(width: 92, height: 92)
                                .background(.indigo.opacity(0.14), in: Circle())

                            Text(profile.name)
                                .font(.title.bold())
                                .multilineTextAlignment(.center)

                            Button("Edit") {
                                draftName = profile.name
                                draftIcon = profile.iconName
                                isEditingInfo = true
                            }
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.indigo)
                        }
                        .padding(.top, 20)

                        VStack(spacing: 12) {
                            Button {
                                isChoosingApps = true
                            } label: {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("Choose Apps")
                                            .font(.headline)
                                            .foregroundStyle(.primary)

                                        if profile.isEmpty {
                                            HStack(spacing: 6) {
                                                Image(systemName: "app")
                                                    .font(.subheadline)
                                                Text("None app")
                                                    .font(.subheadline)
                                            }
                                            .foregroundStyle(.secondary)
                                            } else {
                                                HStack(spacing: 8) {
                                                    Image(systemName: profile.mode == .allowOnly ? "checkmark.shield.fill" : "hand.raised.fill")
                                                        .font(.subheadline.weight(.semibold))
                                                        .foregroundStyle(profile.mode == .allowOnly ? .green : .red)

                                                    StackedSelectionIcons(
                                                        selection: profile.selection,
                                                        sampleAppIDs: profile.sampleAppIDs
                                                    )
                                                }
                                            }
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(
                                    Color(.secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)

                            Button(role: .destructive) {
                                isDeleteConfirmPresented = true
                            } label: {
                                Text("Delete")
                                    .font(.headline)
                                    .foregroundStyle(.red)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(
                                        Color(.secondarySystemGroupedBackground),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal)
                    }
                }
                .background(Color(.systemGroupedBackground))
                .navigationTitle(profile.name)
                .navigationBarTitleDisplayMode(.inline)
                .sheet(isPresented: $isEditingInfo) {
                    ProfileInfoBottomSheet(
                        name: $draftName,
                        iconName: $draftIcon,
                        onDone: {
                            let trimmed = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !trimmed.isEmpty else { return }
                            var updated = profile
                            updated.name = trimmed
                            updated.iconName = draftIcon
                            model.save(updated)
                            isEditingInfo = false
                        }
                    )
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                }
                .sheet(isPresented: $isChoosingApps) {
                    NavigationStack {
                        ChooseAppsView(
                            mode: modeBinding(for: profile),
                            selection: selectionBinding(for: profile),
                            sampleAppIDs: sampleAppIDsBinding(for: profile),
                            showDoneButton: true
                        )
                    }
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                }
                .confirmationDialog(
                    "Delete \"\(profile.name)\"?",
                    isPresented: $isDeleteConfirmPresented,
                    titleVisibility: .visible
                ) {
                    Button("Delete Profile", role: .destructive) {
                        model.delete(profile)
                        dismiss()
                    }
                    Button("Cancel", role: .cancel) {}
                }
            } else {
                ContentUnavailableView("Profile not found", systemImage: "moon.zzz")
            }
        }
    }

    private func modeBinding(for profile: FocusProfile) -> Binding<BlockMode> {
        Binding(
            get: { self.profile?.mode ?? profile.mode },
            set: { newMode in
                var updated = self.profile ?? profile
                updated.mode = newMode
                model.save(updated)
            }
        )
    }

    private func selectionBinding(for profile: FocusProfile) -> Binding<FamilyActivitySelection> {
        Binding(
            get: { self.profile?.selection ?? profile.selection },
            set: { newSelection in
                var updated = self.profile ?? profile
                updated.selection = newSelection
                model.save(updated)
            }
        )
    }

    private func sampleAppIDsBinding(for profile: FocusProfile) -> Binding<Set<String>> {
        Binding(
            get: { self.profile?.sampleAppIDs ?? profile.sampleAppIDs },
            set: { newIDs in
                var updated = self.profile ?? profile
                updated.sampleAppIDs = newIDs
                model.save(updated)
            }
        )
    }
}

private struct StackedSelectionIcons: View {
    let selection: FamilyActivitySelection
    let sampleAppIDs: Set<String>
    private let maxVisible = 5

    private enum TokenItem: Identifiable {
        case sample(SampleApp)
        case application(ApplicationToken)
        case category(ActivityCategoryToken)
        case webDomain(WebDomainToken)

        var id: String {
            switch self {
            case .sample(let app): return "sample-\(app.id)"
            case .application(let token): return "app-\(token.hashValue)"
            case .category(let token): return "cat-\(token.hashValue)"
            case .webDomain(let token): return "web-\(token.hashValue)"
            }
        }
    }

    private var allItems: [TokenItem] {
        SampleApp.apps(for: sampleAppIDs).map(TokenItem.sample)
            + selection.applicationTokens.map(TokenItem.application)
            + selection.categoryTokens.map(TokenItem.category)
            + selection.webDomainTokens.map(TokenItem.webDomain)
    }

    var body: some View {
        let items = Array(allItems.prefix(maxVisible))
        let overflow = max(0, allItems.count - maxVisible)

        HStack(spacing: -8) {
            ForEach(items) { item in
                Group {
                    switch item {
                    case .sample(let app):
                        Image(systemName: app.systemImage)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(app.color, in: Circle())
                    case .application(let token):
                        Label(token).labelStyle(.iconOnly)
                    case .category(let token):
                        Label(token).labelStyle(.iconOnly)
                    case .webDomain(let token):
                        Label(token).labelStyle(.iconOnly)
                    }
                }
                .frame(width: 26, height: 26)
                .background(Color(.tertiarySystemGroupedBackground), in: Circle())
                .overlay(Circle().stroke(Color(.secondarySystemGroupedBackground), lineWidth: 1.5))
                .clipShape(Circle())
            }

            if overflow > 0 {
                Text("+\(overflow)")
                    .font(.caption2.bold())
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
                    .background(Color(.tertiarySystemGroupedBackground), in: Circle())
                    .overlay(Circle().stroke(Color(.secondarySystemGroupedBackground), lineWidth: 1.5))
            }
        }
    }
}

/// Name + icon form shared by "Edit" (Done) and "Create" (Next).
struct ProfileInfoBottomSheet: View {
    @Binding var name: String
    @Binding var iconName: String
    var actionTitle: LocalizedStringKey = "Done"
    let onDone: () -> Void

    private var isDoneDisabled: Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button(actionTitle, action: onDone)
                    .font(.headline)
                    .disabled(isDoneDisabled)
            }
            .padding(.horizontal)
            .padding(.top, 16)
            .padding(.bottom, 8)

            ScrollView {
                VStack(spacing: 20) {
                    Image(systemName: iconName)
                        .font(.system(size: 36, weight: .semibold))
                        .foregroundStyle(.indigo)
                        .frame(width: 80, height: 80)
                        .background(.indigo.opacity(0.14), in: Circle())
                        .frame(maxWidth: .infinity, alignment: .center)

                    TextField("Profile name", text: $name)
                        .textInputAutocapitalization(.words)
                        .padding(14)
                        .frame(maxWidth: .infinity)
                        .background(
                            Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )

                    VStack(alignment: .leading, spacing: 12) {
                        ProfileIconGrid(selectedIcon: $iconName)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .background(
                        Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
                }
                .padding(.horizontal)
                .padding(.top, 4)
                .padding(.bottom, 20)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
}
