import DeepFocusKit
import SwiftUI

struct ProfileEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: FocusProfile
    private let isNew: Bool
    private let onSave: (FocusProfile) -> Void

    init(profile: FocusProfile, onSave: @escaping (FocusProfile) -> Void) {
        _draft = State(initialValue: profile)
        isNew = profile.name.isEmpty
        self.onSave = onSave
    }

    private var trimmedName: String {
        draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var modeLabel: String {
        draft.mode == .allowOnly ? "Allow app from" : "Block app from"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile Name") {
                    HStack(spacing: 12) {
                        Image(systemName: draft.iconName)
                            .font(.title2)
                            .foregroundStyle(.indigo)
                            .frame(width: 44, height: 44)
                            .background(.indigo.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        TextField("e.g. Work", text: $draft.name)
                            .textInputAutocapitalization(.words)
                    }
                    .padding(.vertical, 2)
                }

                Section("Icon") {
                    ProfileIconGrid(selectedIcon: $draft.iconName)
                        .padding(.vertical, 4)
                }

                Section {
                    NavigationLink {
                        ChooseAppsView(mode: $draft.mode, selection: $draft.selection)
                    } label: {
                        Label("Choose Apps", systemImage: "app.badge.checkmark")
                    }
                    LabeledContent("Mode", value: modeLabel)
                    LabeledContent("Apps", value: "\(draft.applicationCount)")
                    LabeledContent("Categories", value: "\(draft.categoryCount)")
                    LabeledContent("Websites", value: "\(draft.webDomainCount)")
                } header: {
                    Text("Apps & Mode")
                } footer: {
                    Text("Selections are private Screen Time tokens; DeepFocus can't see which apps you picked.")
                }
            }
            .navigationTitle(isNew ? "New Profile" : draft.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        draft.name = trimmedName
                        onSave(draft)
                        dismiss()
                    }
                    .disabled(trimmedName.isEmpty)
                }
            }
        }
    }
}

struct ProfileIconGrid: View {
    @Binding var selectedIcon: String

    private static let availableIcons = [
        "moon.fill",
        "briefcase.fill",
        "book.fill",
        "laptopcomputer",
        "brain.head.profile",
        "flame.fill",
        "sparkles",
        "figure.run",
        "headphones",
        "moon.zzz.fill",
        "gamecontroller.fill",
        "leaf.fill",
    ]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 12)], spacing: 12) {
            ForEach(Self.availableIcons, id: \.self) { icon in
                let isSelected = selectedIcon == icon
                Button {
                    selectedIcon = icon
                } label: {
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .frame(width: 44, height: 44)
                        .background(
                            isSelected ? Color.indigo : Color(.tertiarySystemFill),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(icon)
            }
        }
    }
}
