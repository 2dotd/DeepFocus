import SwiftUI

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
