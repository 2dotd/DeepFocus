@testable import DeepFocusKit
import XCTest

final class FocusProfileRepositoryTests: XCTestCase {
    private var repository: UserDefaultsFocusProfileRepository!

    override func setUp() {
        super.setUp()
        repository = UserDefaultsFocusProfileRepository(defaults: makeIsolatedDefaults())
    }

    func testSaveInsertsThenUpdates() throws {
        var profile = FocusProfile(name: "Work")
        try repository.save(profile)

        profile.name = "Deep Work"
        try repository.save(profile)

        let all = try repository.list(filter: .all)
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all.first?.name, "Deep Work")
    }

    func testDelete() throws {
        let profile = FocusProfile(name: "Work")
        try repository.save(profile)
        try repository.delete(id: profile.id)
        XCTAssertNil(try repository.get(id: profile.id))
    }

    func testListFiltersByNameCaseInsensitively() throws {
        try repository.save(FocusProfile(name: "Work", createdAt: date(0)))
        try repository.save(FocusProfile(name: "Homework", createdAt: date(1)))
        try repository.save(FocusProfile(name: "Sleep", createdAt: date(2)))

        let names = try repository.list(filter: FocusProfileFilter(name: "WORK")).map(\.name)
        XCTAssertEqual(names, ["Work", "Homework"])
    }

    func testListFiltersByIDs() throws {
        let work = FocusProfile(name: "Work")
        try repository.save(work)
        try repository.save(FocusProfile(name: "Study"))

        let result = try repository.list(filter: FocusProfileFilter(ids: [work.id]))
        XCTAssertEqual(result.map(\.id), [work.id])
    }

    func testListPaginatesInCreationOrder() throws {
        for index in 0..<5 {
            try repository.save(FocusProfile(name: "P\(index)", createdAt: date(index)))
        }

        let page2 = try repository.list(filter: FocusProfileFilter(base: BaseFilter(current: 2, pageSize: 2)))
        XCTAssertEqual(page2.map(\.name), ["P2", "P3"])

        let beyond = try repository.list(filter: FocusProfileFilter(base: BaseFilter(current: 9, pageSize: 2)))
        XCTAssertTrue(beyond.isEmpty)
    }

    func testSeedRunsOnlyOnce() throws {
        try repository.seedDefaultProfilesIfNeeded()
        XCTAssertEqual(
            try repository.list(filter: .all).map(\.name),
            UserDefaultsFocusProfileRepository.defaultProfileNames
        )

        // User deletes everything; seeding must not bring the defaults back.
        for profile in try repository.list(filter: .all) {
            try repository.delete(id: profile.id)
        }
        try repository.seedDefaultProfilesIfNeeded()
        XCTAssertTrue(try repository.list(filter: .all).isEmpty)
    }

    func testActiveStateRoundTripAndClear() throws {
        let state = ActiveFocusState(profileID: UUID(), activatedAt: date(0), source: .focusFilter)
        try repository.setActiveState(state)
        XCTAssertEqual(try repository.activeState(), state)

        try repository.setActiveState(nil)
        XCTAssertNil(try repository.activeState())
    }

    func testProfileIconAndModeRoundTripAndLegacyDefaults() throws {
        let profile = FocusProfile(name: "Reading", iconName: "book.fill", mode: .allowOnly, blockDuration: 45 * 60)
        try repository.save(profile)

        let loaded = try XCTUnwrap(try repository.get(id: profile.id))
        XCTAssertEqual(loaded.iconName, "book.fill")
        XCTAssertEqual(loaded.mode, .allowOnly)
        XCTAssertEqual(loaded.blockDuration, 45 * 60)

        let selectionData = try JSONEncoder().encode(profile.selection)
        let selectionJSON = try XCTUnwrap(String(data: selectionData, encoding: .utf8))
        let legacyJSON = #"{"id":"\#(UUID().uuidString)","name":"Legacy","selection":\#(selectionJSON),"createdAt":0,"updatedAt":0}"#
        let decoded = try JSONDecoder().decode(FocusProfile.self, from: Data(legacyJSON.utf8))
        XCTAssertEqual(decoded.iconName, FocusProfile.defaultIconName)
        XCTAssertEqual(decoded.mode, .block)
        XCTAssertNil(decoded.blockDuration)
        XCTAssertFalse(decoded.showOnLockScreen)
        XCTAssertFalse(decoded.hidesNotificationBadges)
    }

    func testEventsAreNewestFirstAndCapped() throws {
        let total = UserDefaultsFocusProfileRepository.maxStoredEvents + 5
        for index in 0..<total {
            try repository.appendEvent(FocusEvent(date: date(index), kind: .shieldsApplied, source: .manual))
        }

        let events = try repository.events(limit: 1_000)
        XCTAssertEqual(events.count, UserDefaultsFocusProfileRepository.maxStoredEvents)
        XCTAssertEqual(events.first?.date, date(total - 1))
    }

    private func date(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: 1_700_000_000 + TimeInterval(offset))
    }
}
