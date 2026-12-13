import DeepFocusKit
import FamilyControls
import ManagedSettings
import SwiftUI

struct ChooseAppsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Binding var mode: BlockMode
    @Binding var selection: FamilyActivitySelection
    @Binding var sampleAppIDs: Set<String>
    var showDoneButton = false

    @State private var isAppPickerPresented = false

    private var modeDescription: LocalizedStringKey {
        switch mode {
        case .block:
            return "Selected apps and websites are blocked while this profile is active."
        case .allowOnly:
            return "Everything else is blocked except the apps and websites you select."
        }
    }

    private var selectedCount: Int {
        selection.applicationTokens.count
            + selection.categoryTokens.count
            + selection.webDomainTokens.count
            + sampleAppIDs.count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 10) {
                    Image(systemName: "app.badge.checkmark")
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(.indigo)
                        .frame(width: 60, height: 60)
                        .background(.indigo.opacity(0.14), in: Circle())

                    Text("Choose app to focus deeply")
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 12)

                VStack(spacing: 8) {
                    VStack(spacing: 0) {
                        ModeSelectionRow(
                            title: "Block app from",
                            systemImage: "hand.raised.fill",
                            iconColor: .red,
                            isSelected: mode == .block
                        ) {
                            mode = .block
                        }

                        Divider()
                            .padding(.leading, 48)

                        ModeSelectionRow(
                            title: "Allow app from",
                            systemImage: "checkmark.shield.fill",
                            iconColor: .green,
                            isSelected: mode == .allowOnly
                        ) {
                            mode = .allowOnly
                        }
                    }
                    .background(
                        Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )

                    Text(modeDescription)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 8)
                }

                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Apps")
                            .font(.headline)
                        Spacer()
                        if selectedCount > 0 {
                            Text("\(selectedCount) selected")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    // Home-screen style grid: "Add Apps" first, then each chosen app.
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 16) {
                        AddAppsTile { isAppPickerPresented = true }

                        ForEach(SampleApp.apps(for: sampleAppIDs)) { app in
                            AppTile(name: app.name, onRemove: { sampleAppIDs.remove(app.id) }) {
                                SampleAppIcon(app: app, size: 60)
                            }
                        }
                        ForEach(Array(selection.applicationTokens), id: \.self) { token in
                            AppTile(onRemove: { selection.applicationTokens.remove(token) }) {
                                Label(token).labelStyle(.iconOnly).scaleEffect(2.2)
                            } title: {
                                Label(token).labelStyle(.titleOnly)
                            }
                        }
                        ForEach(Array(selection.categoryTokens), id: \.self) { token in
                            AppTile(onRemove: { selection.categoryTokens.remove(token) }) {
                                Label(token).labelStyle(.iconOnly).scaleEffect(2.2)
                            } title: {
                                Label(token).labelStyle(.titleOnly)
                            }
                        }
                        ForEach(Array(selection.webDomainTokens), id: \.self) { token in
                            AppTile(onRemove: { selection.webDomainTokens.remove(token) }) {
                                Label(token).labelStyle(.iconOnly).scaleEffect(2.2)
                            } title: {
                                Label(token).labelStyle(.titleOnly)
                            }
                        }
                    }
                    .animation(.snappy, value: sampleAppIDs)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showDoneButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $isAppPickerPresented) {
            NavigationStack {
                Group {
                    if model.isAuthorized {
                        FamilyActivityPicker(selection: $selection)
                    } else {
                        SampleAppPickerList(selectedIDs: $sampleAppIDs)
                    }
                }
                .navigationTitle("Apps")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { isAppPickerPresented = false }
                    }
                }
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
    }
}

/// The dashed "+" tile that opens the picker.
private struct AddAppsTile: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: "plus")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.indigo)
                    .frame(width: 60, height: 60)
                    .background(
                        Color.indigo.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.indigo.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [5]))
                    )
                Text("Add Apps")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
    }
}

/// One app on the grid: 60pt icon, name underneath, "–" badge to remove.
private struct AppTile<Icon: View, Title: View>: View {
    let onRemove: () -> Void
    @ViewBuilder let icon: () -> Icon
    @ViewBuilder let title: () -> Title

    init(
        onRemove: @escaping () -> Void,
        @ViewBuilder icon: @escaping () -> Icon,
        @ViewBuilder title: @escaping () -> Title
    ) {
        self.onRemove = onRemove
        self.icon = icon
        self.title = title
    }

    var body: some View {
        VStack(spacing: 6) {
            icon()
                .frame(width: 60, height: 60)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(alignment: .topLeading) {
                    Button(action: onRemove) {
                        Image(systemName: "minus.circle.fill")
                            .font(.system(size: 20))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, Color(.systemGray))
                    }
                    .buttonStyle(.plain)
                    .offset(x: -7, y: -7)
                    .accessibilityLabel("Remove")
                }
            title()
                .font(.caption)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .transition(.scale.combined(with: .opacity))
    }
}

extension AppTile where Title == Text {
    init(name: String, onRemove: @escaping () -> Void, @ViewBuilder icon: @escaping () -> Icon) {
        self.init(onRemove: onRemove, icon: icon) { Text(name) }
    }
}

private struct ModeSelectionRow: View {
    let title: LocalizedStringKey
    let systemImage: String
    let iconColor: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.body.weight(.medium))
                    .foregroundStyle(iconColor)
                    .frame(width: 24)

                Text(title)
                    .font(.body)
                    .foregroundStyle(.primary)

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.indigo)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
