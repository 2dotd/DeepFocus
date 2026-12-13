import Foundation

/// Persistence for Focus Profiles and the enforcement state shared with extensions.
public protocol FocusProfileRepository: AnyObject {
    func list(filter: FocusProfileFilter) throws -> [FocusProfile]
    func get(id: UUID) throws -> FocusProfile?
    func save(_ profile: FocusProfile) throws
    func delete(id: UUID) throws

    func activeState() throws -> ActiveFocusState?
    func setActiveState(_ state: ActiveFocusState?) throws

    func events(limit: Int) throws -> [FocusEvent]
    func appendEvent(_ event: FocusEvent) throws

    /// Creates the starter profiles (Work, Study, Sleep) once per install.
    func seedDefaultProfilesIfNeeded() throws
}

/// JSON-in-UserDefaults implementation. Pass `AppGroup.defaults` so the app,
/// the Focus Filter intent and the extensions all see the same data.
public final class UserDefaultsFocusProfileRepository: FocusProfileRepository {
    enum Key {
        static let profiles = "deepfocus.profiles.v1"
        static let activeState = "deepfocus.activeState.v1"
        static let events = "deepfocus.events.v1"
        static let seeded = "deepfocus.seeded.v1"
    }

    public static let defaultProfileNames = ["Work", "Study", "Sleep"]
    private static let defaultProfileIcons: [String: String] = [
        "Work": "briefcase.fill",
        "Study": "book.fill",
        "Sleep": "moon.zzz.fill",
    ]
    public static let maxStoredEvents = 50

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let lock = NSLock()

    public init(defaults: UserDefaults = AppGroup.defaults) {
        self.defaults = defaults
    }

    // MARK: Profiles

    public func list(filter: FocusProfileFilter) throws -> [FocusProfile] {
        var items = try locked { try loadProfiles() }
            .sorted { $0.createdAt < $1.createdAt }

        if let name = filter.name?.trimmingCharacters(in: .whitespaces), !name.isEmpty {
            items = items.filter { $0.name.localizedCaseInsensitiveContains(name) }
        }
        if let ids = filter.ids {
            items = items.filter { ids.contains($0.id) }
        }
        return filter.base.paginate(items)
    }

    public func get(id: UUID) throws -> FocusProfile? {
        try locked { try loadProfiles().first { $0.id == id } }
    }

    public func save(_ profile: FocusProfile) throws {
        try locked {
            var profiles = try loadProfiles()
            if let index = profiles.firstIndex(where: { $0.id == profile.id }) {
                profiles[index] = profile
            } else {
                profiles.append(profile)
            }
            try store(profiles, forKey: Key.profiles)
        }
    }

    public func delete(id: UUID) throws {
        try locked {
            let profiles = try loadProfiles().filter { $0.id != id }
            try store(profiles, forKey: Key.profiles)
        }
    }

    public func seedDefaultProfilesIfNeeded() throws {
        try locked {
            guard !defaults.bool(forKey: Key.seeded) else { return }
            if try loadProfiles().isEmpty {
                let base = Date()
                let profiles = Self.defaultProfileNames.enumerated().map { offset, name in
                    // Offset creation dates so list order stays stable.
                    let date = base.addingTimeInterval(TimeInterval(offset))
                    let iconName = Self.defaultProfileIcons[name] ?? FocusProfile.defaultIconName
                    return FocusProfile(name: name, iconName: iconName, createdAt: date, updatedAt: date)
                }
                try store(profiles, forKey: Key.profiles)
            }
            defaults.set(true, forKey: Key.seeded)
        }
    }

    // MARK: Active state

    public func activeState() throws -> ActiveFocusState? {
        try locked { try load(ActiveFocusState.self, forKey: Key.activeState) }
    }

    public func setActiveState(_ state: ActiveFocusState?) throws {
        try locked {
            if let state {
                try store(state, forKey: Key.activeState)
            } else {
                defaults.removeObject(forKey: Key.activeState)
            }
        }
    }

    // MARK: Events

    public func events(limit: Int) throws -> [FocusEvent] {
        try locked { Array((try load([FocusEvent].self, forKey: Key.events) ?? []).prefix(limit)) }
    }

    public func appendEvent(_ event: FocusEvent) throws {
        try locked {
            var events = try load([FocusEvent].self, forKey: Key.events) ?? []
            events.insert(event, at: 0)
            try store(Array(events.prefix(Self.maxStoredEvents)), forKey: Key.events)
        }
    }

    // MARK: Private

    private func loadProfiles() throws -> [FocusProfile] {
        try load([FocusProfile].self, forKey: Key.profiles) ?? []
    }

    private func load<T: Decodable>(_ type: T.Type, forKey key: String) throws -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try decoder.decode(T.self, from: data)
    }

    private func store<T: Encodable>(_ value: T, forKey key: String) throws {
        defaults.set(try encoder.encode(value), forKey: key)
    }

    private func locked<T>(_ body: () throws -> T) rethrows -> T {
        lock.lock()
        defer { lock.unlock() }
        return try body()
    }
}
