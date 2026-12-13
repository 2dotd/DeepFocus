import DeepFocusKit
import SwiftUI

/// Shows when shields were applied/cleared and by whom: the main tool for the
/// PoC checklist ("did the Focus Filter intent actually run?").
struct ActivityLogView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            if model.events.isEmpty {
                ContentUnavailableView(
                    "No activity yet",
                    systemImage: "clock",
                    description: Text("Turn on a DeepFocus control in Control Center, then come back.")
                )
            }
            ForEach(model.events) { event in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: icon(for: event.kind))
                        .foregroundStyle(color(for: event.kind))
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title(for: event)).font(.subheadline.bold())
                        if let message = event.message {
                            Text(message).font(.caption).foregroundStyle(.secondary)
                        }
                        Text("\(event.source.label) · \(event.date.formatted(date: .abbreviated, time: .standard))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Activity Log")
        .refreshable { model.reload() }
        .onAppear { model.reload() }
    }

    private func title(for event: FocusEvent) -> String {
        switch event.kind {
        case .shieldsApplied: return "Blocking \(event.profileName ?? "profile")"
        case .shieldsCleared: return event.profileName.map { "Stopped \($0)" } ?? "Restrictions cleared"
        case .failed: return "Could not apply profile"
        }
    }

    private func icon(for kind: FocusEvent.Kind) -> String {
        switch kind {
        case .shieldsApplied: return "lock.fill"
        case .shieldsCleared: return "lock.open"
        case .failed: return "exclamationmark.triangle.fill"
        }
    }

    private func color(for kind: FocusEvent.Kind) -> Color {
        switch kind {
        case .shieldsApplied: return .indigo
        case .shieldsCleared: return .secondary
        case .failed: return .orange
        }
    }
}
