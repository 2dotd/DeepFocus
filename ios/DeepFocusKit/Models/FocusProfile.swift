import FamilyControls
import Foundation

/// A named set of apps, categories and web domains to restrict while a Focus is on.
///
/// The selection holds opaque Screen Time tokens: the app can never see which
/// apps the user picked, only pass them to ManagedSettings.
public struct FocusProfile: Identifiable, Codable, Equatable {
    public static let defaultIconName = "moon.fill"
    /// "Block for" choices in seconds; `nil` = until turned off.
    /// DeviceActivity needs ≥ 15 minutes, so that's the shortest timed option.
    public static let durationPresets: [TimeInterval?] = [
        nil, 15 * 60, 30 * 60, 45 * 60, 60 * 60, 2 * 60 * 60, 3 * 60 * 60, 4 * 60 * 60,
    ]

    public var id: UUID
    public var name: String
    public var iconName: String
    public var mode: BlockMode
    public var selection: FamilyActivitySelection
    public var sampleAppIDs: Set<String>
    /// How long a session lasts when started; `nil` = until turned off.
    public var blockDuration: TimeInterval?
    /// Options sheet: show the active session on the Lock Screen.
    public var showOnLockScreen: Bool
    /// Options sheet: hide app badges while this profile is active.
    public var hidesNotificationBadges: Bool
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        iconName: String = FocusProfile.defaultIconName,
        mode: BlockMode = .block,
        selection: FamilyActivitySelection = FamilyActivitySelection(),
        sampleAppIDs: Set<String> = [],
        blockDuration: TimeInterval? = nil,
        showOnLockScreen: Bool = false,
        hidesNotificationBadges: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.mode = mode
        self.selection = selection
        self.sampleAppIDs = sampleAppIDs
        self.blockDuration = blockDuration
        self.showOnLockScreen = showOnLockScreen
        self.hidesNotificationBadges = hidesNotificationBadges
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, iconName, mode, selection, sampleAppIDs, blockDuration
        case showOnLockScreen, hidesNotificationBadges, createdAt, updatedAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        iconName = try container.decodeIfPresent(String.self, forKey: .iconName) ?? Self.defaultIconName
        mode = try container.decodeIfPresent(BlockMode.self, forKey: .mode) ?? .block
        selection = try container.decode(FamilyActivitySelection.self, forKey: .selection)
        sampleAppIDs = try container.decodeIfPresent(Set<String>.self, forKey: .sampleAppIDs) ?? []
        blockDuration = try container.decodeIfPresent(TimeInterval.self, forKey: .blockDuration)
        showOnLockScreen = try container.decodeIfPresent(Bool.self, forKey: .showOnLockScreen) ?? false
        hidesNotificationBadges = try container.decodeIfPresent(Bool.self, forKey: .hidesNotificationBadges) ?? false
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
    }

    public var applicationCount: Int { selection.applicationTokens.count + sampleAppIDs.count }
    public var categoryCount: Int { selection.categoryTokens.count }
    public var webDomainCount: Int { selection.webDomainTokens.count }

    public var blockedItemCount: Int { applicationCount + categoryCount + webDomainCount }
    public var isEmpty: Bool { blockedItemCount == 0 }
}

/// How a profile's selection is enforced.
public enum BlockMode: String, Codable, CaseIterable {
    /// Shield the selected apps and websites.
    case block
    /// Shield everything except the selected apps and websites.
    case allowOnly
}

/// The profile currently being enforced, if any.
public struct ActiveFocusState: Codable, Equatable {
    public enum Source: String, Codable {
        /// Legacy: the removed iOS Focus Filter. Kept so stored history still decodes.
        case focusFilter
        case controlCenter
        case manual
        /// A timed session reached its end.
        case timer
    }

    public var profileID: UUID
    public var activatedAt: Date
    public var source: Source
    public var mode: BlockMode
    /// When a timed session ends; `nil` = blocks until the Focus ends.
    public var expiresAt: Date?

    public init(
        profileID: UUID,
        activatedAt: Date,
        source: Source,
        mode: BlockMode = .block,
        expiresAt: Date? = nil
    ) {
        self.profileID = profileID
        self.activatedAt = activatedAt
        self.source = source
        self.mode = mode
        self.expiresAt = expiresAt
    }

    private enum CodingKeys: String, CodingKey {
        case profileID, activatedAt, source, mode, expiresAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        profileID = try container.decode(UUID.self, forKey: .profileID)
        activatedAt = try container.decode(Date.self, forKey: .activatedAt)
        source = try container.decode(Source.self, forKey: .source)
        // States saved before modes existed were always "block".
        mode = try container.decodeIfPresent(BlockMode.self, forKey: .mode) ?? .block
        expiresAt = try container.decodeIfPresent(Date.self, forKey: .expiresAt)
    }
}

/// A diagnostic record used to validate PoC behaviour (did the intent fire? when?).
public struct FocusEvent: Identifiable, Codable, Equatable {
    public enum Kind: String, Codable {
        case shieldsApplied
        case shieldsCleared
        case failed
    }

    public var id: UUID
    public var date: Date
    public var kind: Kind
    public var source: ActiveFocusState.Source
    public var profileName: String?
    public var message: String?

    public init(
        id: UUID = UUID(),
        date: Date,
        kind: Kind,
        source: ActiveFocusState.Source,
        profileName: String? = nil,
        message: String? = nil
    ) {
        self.id = id
        self.date = date
        self.kind = kind
        self.source = source
        self.profileName = profileName
        self.message = message
    }
}
