import AppIntents
import DeepFocusKit
import Foundation

/// Exposes DeepFocus profiles to the Focus Filter picker in Settings.
struct FocusProfileEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Focus Profile"
    static let defaultQuery = FocusProfileQuery()

    let id: UUID
    let name: String
    let iconName: String
    let blockedItemCount: Int

    init(profile: FocusProfile) {
        id = profile.id
        name = profile.name
        iconName = profile.iconName
        blockedItemCount = profile.blockedItemCount
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            subtitle: blockedItemCount == 0 ? "No apps selected" : "\(blockedItemCount) items blocked",
            image: .init(systemName: iconName)
        )
    }
}

struct FocusProfileQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [FocusProfileEntity] {
        try repository()
            .list(filter: FocusProfileFilter(ids: Set(identifiers)))
            .map(FocusProfileEntity.init)
    }

    func suggestedEntities() async throws -> [FocusProfileEntity] {
        try repository().list(filter: .all).map(FocusProfileEntity.init)
    }

    private func repository() -> FocusProfileRepository {
        UserDefaultsFocusProfileRepository()
    }
}
