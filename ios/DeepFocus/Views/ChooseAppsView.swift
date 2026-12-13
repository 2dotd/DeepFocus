import DeepFocusKit
import FamilyControls
import ManagedSettings
import SwiftUI

struct ChooseAppsView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var mode: BlockMode
    @Binding var selection: FamilyActivitySelection
    var showDoneButton = false

    @State private var isAppPickerPresented = false

    private var modeDescription: String {
        switch mode {
        case .block:
            return "Selected apps and websites are blocked while this profile is active."
        case .allowOnly:
            return "Everything else is blocked except the apps and websites you select."
        }
    }

    private var selectedCount: Int {
        selection.applicationTokens.count + selection.categoryTokens.count + selection.webDomainTokens.count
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
                    Button {
                        isAppPickerPresented = true
                    } label: {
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

                    if selectedCount > 0 {
                        Divider()

                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8)], alignment: .leading, spacing: 8) {
                            ForEach(Array(selection.applicationTokens), id: \.self) { token in
                                Label(token)
                                    .labelStyle(.titleAndIcon)
                                    .lineLimit(1)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(.tertiarySystemFill), in: Capsule())
                            }
                            ForEach(Array(selection.categoryTokens), id: \.self) { token in
                                Label(token)
                                    .labelStyle(.titleAndIcon)
                                    .lineLimit(1)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(.tertiarySystemFill), in: Capsule())
                            }
                            ForEach(Array(selection.webDomainTokens), id: \.self) { token in
                                Label(token)
                                    .labelStyle(.titleAndIcon)
                                    .lineLimit(1)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(.tertiarySystemFill), in: Capsule())
                            }
                        }
                    }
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
                FamilyActivityPicker(selection: $selection)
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

private struct ModeSelectionRow: View {
    let title: String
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
