@testable import DeepFocusKit

import XCTest

final class FocusManagerTests: XCTestCase {
    private var repository: UserDefaultsFocusProfileRepository!
    private var blocker: SpyBlocker!
    private var authorization: StubAuthorization!
    private var scheduler: SpyScheduler!
    private var manager: FocusManager!
    private var currentDate = Date(timeIntervalSince1970: 1_700_000_000)
    private var fixedNow: Date { Date(timeIntervalSince1970: 1_700_000_000) }

    override func setUp() {
        super.setUp()
        repository = UserDefaultsFocusProfileRepository(defaults: makeIsolatedDefaults())
        blocker = SpyBlocker()
        authorization = StubAuthorization()
        scheduler = SpyScheduler()
        currentDate = fixedNow
        manager = FocusManager(
            repository: repository,
            blocker: blocker,
            authorization: authorization,
            scheduler: scheduler,
            now: { [unowned self] in self.currentDate }
        )
    }

    // MARK: Control Center toggle

    func testTurningOnAppliesShieldsAndRecordsState() throws {
        let profile = try saveBlockableProfile(name: "Work")

        try manager.setEnabled(true, profileID: profile.id, mode: .block, source: .controlCenter)

        XCTAssertEqual(blocker.appliedProfiles.map(\.id), [profile.id])
        XCTAssertEqual(
            try repository.activeState(),
            ActiveFocusState(profileID: profile.id, activatedAt: fixedNow, source: .controlCenter)
        )
        XCTAssertEqual(try repository.events(limit: 1).first?.kind, .shieldsApplied)
    }

    func testTurningOffActiveProfileClearsShields() throws {
        let profile = try saveBlockableProfile(name: "Work")
        try manager.setEnabled(true, profileID: profile.id, mode: .block, source: .controlCenter)

        try manager.setEnabled(false, profileID: profile.id, mode: .block, source: .controlCenter)

        XCTAssertEqual(blocker.clearCount, 1)
        XCTAssertNil(try repository.activeState())
        let event = try XCTUnwrap(try repository.events(limit: 1).first)
        XCTAssertEqual(event.kind, .shieldsCleared)
        XCTAssertEqual(event.profileName, "Work")
    }

    func testTurningOffOtherProfileKeepsActiveSession() throws {
        let work = try saveBlockableProfile(name: "Work")
        let study = try saveBlockableProfile(name: "Study")
        try manager.setEnabled(true, profileID: work.id, mode: .block, source: .controlCenter)

        try manager.setEnabled(false, profileID: study.id, mode: .block, source: .controlCenter)

        XCTAssertEqual(blocker.clearCount, 0)
        XCTAssertEqual(try repository.activeState()?.profileID, work.id)
    }

    func testLegacyFocusFilterSourceStillDecodes() throws {
        let legacy = #"{"profileID":"\#(UUID().uuidString)","activatedAt":0,"source":"focusFilter"}"#
        let state = try JSONDecoder().decode(ActiveFocusState.self, from: Data(legacy.utf8))
        XCTAssertEqual(state.source, .focusFilter)
    }

    func testAllowOnlyModeIsPassedToBlockerAndStored() throws {
        let profile = try saveBlockableProfile(name: "Work")

        try manager.setEnabled(true, profileID: profile.id, mode: .allowOnly, source: .controlCenter)

        XCTAssertEqual(blocker.appliedModes, [.allowOnly])
        XCTAssertEqual(try repository.activeState()?.mode, .allowOnly)
    }

    func testRefreshKeepsAllowOnlyMode() throws {
        let profile = try saveBlockableProfile(name: "Work")
        try manager.setEnabled(true, profileID: profile.id, mode: .allowOnly, source: .controlCenter)

        try manager.refreshIfActive(profileID: profile.id)

        XCTAssertEqual(blocker.appliedModes, [.allowOnly, .allowOnly])
    }

    func testActiveStateSavedBeforeModesDecodesAsBlock() throws {
        let legacy = #"{"profileID":"\#(UUID().uuidString)","activatedAt":0,"source":"manual"}"#
        let state = try JSONDecoder().decode(ActiveFocusState.self, from: Data(legacy.utf8))
        XCTAssertEqual(state.mode, .block)
    }

    func testStartingAnotherProfileReplacesActiveOne() throws {
        let work = try saveBlockableProfile(name: "Work")
        let study = try saveBlockableProfile(name: "Study")

        try manager.setEnabled(true, profileID: work.id, mode: .block, source: .controlCenter)
        try manager.setEnabled(true, profileID: study.id, mode: .block, source: .controlCenter)

        XCTAssertEqual(blocker.appliedProfiles.map(\.name), ["Work", "Study"])
        XCTAssertEqual(try repository.activeState()?.profileID, study.id)
    }

    // MARK: Failures clear stale shields

    func testNotAuthorizedThrowsAndClears() throws {
        let profile = try saveBlockableProfile(name: "Work")
        authorization.isAuthorized = false

        XCTAssertThrowsError(try manager.setEnabled(true, profileID: profile.id, mode: .block, source: .controlCenter)) {
            XCTAssertEqual($0 as? FocusManagerError, .notAuthorized)
        }
        XCTAssertTrue(blocker.appliedProfiles.isEmpty)
        XCTAssertEqual(blocker.clearCount, 1)
        XCTAssertEqual(try repository.events(limit: 1).first?.kind, .failed)
    }

    func testMissingProfileThrowsAndClearsPreviousShields() throws {
        let work = try saveBlockableProfile(name: "Work")
        try manager.setEnabled(true, profileID: work.id, mode: .block, source: .controlCenter)
        let missing = UUID()

        XCTAssertThrowsError(try manager.setEnabled(true, profileID: missing, mode: .block, source: .controlCenter)) {
            XCTAssertEqual($0 as? FocusManagerError, .profileNotFound(missing))
        }
        XCTAssertEqual(blocker.clearCount, 1)
        XCTAssertNil(try repository.activeState())
    }

    func testEmptySelectionThrows() throws {
        let empty = try saveBlockableProfile(name: "Empty")
        blocker.emptyProfileNames = ["Empty"]

        XCTAssertThrowsError(try manager.activate(profileID: empty.id, source: .manual)) {
            XCTAssertEqual($0 as? FocusManagerError, .emptySelection(profileName: "Empty"))
        }
    }

    // MARK: Profile lifecycle

    func testRefreshIfActiveReappliesEditedProfile() throws {
        var profile = try saveBlockableProfile(name: "Work")
        try manager.activate(profileID: profile.id, source: .manual)

        profile.name = "Deep Work"
        try repository.save(profile)
        try manager.refreshIfActive(profileID: profile.id)

        XCTAssertEqual(blocker.appliedProfiles.last?.name, "Deep Work")
        XCTAssertEqual(try repository.activeState()?.source, .manual)
    }

    func testRefreshIfActiveIgnoresInactiveProfile() throws {
        let profile = try saveBlockableProfile(name: "Work")
        try manager.refreshIfActive(profileID: profile.id)
        XCTAssertTrue(blocker.appliedProfiles.isEmpty)
    }

    func testDeletingActiveProfileLiftsRestrictions() throws {
        let profile = try saveBlockableProfile(name: "Work")
        try manager.activate(profileID: profile.id, source: .manual)

        try manager.deleteProfile(id: profile.id)

        XCTAssertEqual(blocker.clearCount, 1)
        XCTAssertNil(try repository.activeState())
        XCTAssertNil(try repository.get(id: profile.id))
    }

    // MARK: Timed sessions

    func testTimedSessionStoresEndAndSchedulesUnblock() throws {
        let profile = try saveBlockableProfile(name: "Work")

        try manager.setEnabled(true, profileID: profile.id, mode: .block, duration: 30 * 60, source: .controlCenter)

        let end = fixedNow.addingTimeInterval(30 * 60)
        XCTAssertEqual(scheduler.scheduledEnds, [end])
        XCTAssertEqual(try repository.activeState()?.expiresAt, end)
    }

    func testUntilTurnedOffCancelsAnyPreviousTimer() throws {
        let profile = try saveBlockableProfile(name: "Work")

        try manager.setEnabled(true, profileID: profile.id, mode: .block, duration: nil, source: .controlCenter)

        XCTAssertTrue(scheduler.scheduledEnds.isEmpty)
        XCTAssertEqual(scheduler.cancelCount, 1)
        XCTAssertNil(try repository.activeState()?.expiresAt)
    }

    func testExpireIfNeededClearsOnlyAfterEndTime() throws {
        let profile = try saveBlockableProfile(name: "Work")
        try manager.setEnabled(true, profileID: profile.id, mode: .block, duration: 15 * 60, source: .controlCenter)

        currentDate = fixedNow.addingTimeInterval(10 * 60)
        XCTAssertFalse(try manager.expireIfNeeded())
        XCTAssertNotNil(try repository.activeState())

        currentDate = fixedNow.addingTimeInterval(15 * 60)
        XCTAssertTrue(try manager.expireIfNeeded())
        XCTAssertNil(try repository.activeState())
        XCTAssertEqual(blocker.clearCount, 1)
        XCTAssertEqual(try repository.events(limit: 1).first?.source, .timer)
    }

    func testExpireIfNeededToleranceAcceptsEarlyCallback() throws {
        let profile = try saveBlockableProfile(name: "Work")
        try manager.setEnabled(true, profileID: profile.id, mode: .block, duration: 15 * 60, source: .controlCenter)

        currentDate = fixedNow.addingTimeInterval(15 * 60 - 30)
        XCTAssertTrue(try manager.expireIfNeeded(tolerance: 60))
    }

    func testExpireIfNeededIgnoresUntimedSession() throws {
        let profile = try saveBlockableProfile(name: "Work")
        try manager.setEnabled(true, profileID: profile.id, mode: .block, source: .controlCenter)

        currentDate = fixedNow.addingTimeInterval(24 * 60 * 60)
        XCTAssertFalse(try manager.expireIfNeeded())
    }

    func testSchedulingFailureKeepsShieldsAndLogsIt() throws {
        let profile = try saveBlockableProfile(name: "Work")
        scheduler.shouldFail = true

        try manager.setEnabled(true, profileID: profile.id, mode: .block, duration: 60 * 60, source: .controlCenter)

        XCTAssertEqual(blocker.appliedProfiles.count, 1)
        XCTAssertNotNil(try repository.activeState())
        let message = try XCTUnwrap(try repository.events(limit: 1).first?.message)
        XCTAssertTrue(message.contains("Couldn't schedule auto-unblock"))
    }

    func testRefreshKeepsOriginalEndTime() throws {
        let profile = try saveBlockableProfile(name: "Work")
        try manager.setEnabled(true, profileID: profile.id, mode: .block, duration: 60 * 60, source: .controlCenter)

        currentDate = fixedNow.addingTimeInterval(20 * 60)
        try manager.refreshIfActive(profileID: profile.id)

        XCTAssertEqual(try repository.activeState()?.expiresAt, fixedNow.addingTimeInterval(60 * 60))
    }

    func testRefreshAfterEndTimeUnblocksInsteadOfReapplying() throws {
        let profile = try saveBlockableProfile(name: "Work")
        try manager.setEnabled(true, profileID: profile.id, mode: .block, duration: 15 * 60, source: .controlCenter)

        currentDate = fixedNow.addingTimeInterval(16 * 60)
        try manager.refreshIfActive(profileID: profile.id)

        XCTAssertEqual(blocker.appliedProfiles.count, 1)
        XCTAssertNil(try repository.activeState())
    }

    func testTurningOffCancelsTimer() throws {
        let profile = try saveBlockableProfile(name: "Work")
        try manager.setEnabled(true, profileID: profile.id, mode: .block, duration: 60 * 60, source: .controlCenter)

        try manager.deactivate(source: .controlCenter)

        XCTAssertGreaterThanOrEqual(scheduler.cancelCount, 1)
        XCTAssertNil(try repository.activeState())
    }

    // MARK: Helpers

    /// Real Screen Time tokens can't be created in tests; `SpyBlocker.canBlock`
    /// decides blockability instead, so an empty selection is fine here.
    private func saveBlockableProfile(name: String) throws -> FocusProfile {
        let profile = FocusProfile(name: name)
        try repository.save(profile)
        return profile
    }
}
