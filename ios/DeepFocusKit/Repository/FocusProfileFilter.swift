import Foundation

/// Paging shared by every repository list filter.
/// `pageSize == 0` means "no paging, return everything".
public struct BaseFilter: Equatable {
    public var current: Int
    public var pageSize: Int

    public init(current: Int = 1, pageSize: Int = 0) {
        self.current = current
        self.pageSize = pageSize
    }

    func paginate<T>(_ items: [T]) -> [T] {
        guard pageSize > 0 else { return items }
        let start = (max(current, 1) - 1) * pageSize
        guard start < items.count else { return [] }
        return Array(items[start..<min(start + pageSize, items.count)])
    }
}

/// Filter for `FocusProfileRepository.list(filter:)`.
/// Add new criteria here; the repository signature stays unchanged.
public struct FocusProfileFilter: Equatable {
    public var base: BaseFilter
    /// Case-insensitive substring match on the profile name.
    public var name: String?
    public var ids: Set<UUID>?

    public init(base: BaseFilter = BaseFilter(), name: String? = nil, ids: Set<UUID>? = nil) {
        self.base = base
        self.name = name
        self.ids = ids
    }

    public static let all = FocusProfileFilter()
}
