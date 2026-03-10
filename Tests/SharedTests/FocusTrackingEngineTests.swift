import Shared
import XCTest

private final class MockFocusPersistence: FocusSessionPersisting, @unchecked Sendable {
    var stored: [FocusSession] = []

    func loadFocusSessions() -> [FocusSession] {
        stored
    }

    func saveFocusSessions(_ sessions: [FocusSession]) {
        stored = sessions
    }
}

@MainActor
final class FocusTrackingEngineTests: XCTestCase {
    func testStartFocusCreatesSession() {
        let persistence = MockFocusPersistence()
        let engine = FocusTrackingEngine(persistenceService: persistence)

        let blockID = UUID()
        engine.startFocus(blockID: blockID)

        XCTAssertTrue(engine.isFocusing)
        XCTAssertEqual(engine.sessions.count, 1)
        XCTAssertEqual(engine.currentSession?.blockID, blockID)
        XCTAssertTrue(engine.currentSession?.isOpen ?? false)
        XCTAssertEqual(persistence.stored.count, 1)
    }

    func testPauseFocusClosesSession() {
        let persistence = MockFocusPersistence()
        let engine = FocusTrackingEngine(persistenceService: persistence)

        let blockID = UUID()
        engine.startFocus(blockID: blockID)
        engine.pauseFocus()

        XCTAssertFalse(engine.isFocusing)
        XCTAssertNil(engine.currentSession)
        XCTAssertEqual(engine.sessions.count, 1)
        XCTAssertNotNil(engine.sessions.first?.endDate)
    }

    func testMultipleStartPauseCreatesMultipleSessions() {
        let persistence = MockFocusPersistence()
        let engine = FocusTrackingEngine(persistenceService: persistence)

        let blockID = UUID()
        engine.startFocus(blockID: blockID)
        engine.pauseFocus()
        engine.startFocus(blockID: blockID)
        engine.pauseFocus()

        XCTAssertEqual(engine.sessions.count, 2)
        XCTAssertTrue(engine.sessions.allSatisfy { !$0.isOpen })
    }

    func testForceEndFocusClosesAtGivenDate() {
        let persistence = MockFocusPersistence()
        let engine = FocusTrackingEngine(persistenceService: persistence)

        let blockID = UUID()
        engine.startFocus(blockID: blockID)

        let endDate = Date().addingTimeInterval(100)
        engine.forceEndFocus(at: endDate)

        XCTAssertFalse(engine.isFocusing)
        XCTAssertEqual(engine.sessions.first?.endDate, endDate)
    }

    func testCloseOrphanedSessions() {
        let blockID = UUID()
        let orphanedSession = FocusSession(
            blockID: blockID,
            startDate: Date().addingTimeInterval(-5000),
            endDate: nil
        )
        let persistence = MockFocusPersistence()
        persistence.stored = [orphanedSession]

        let engine = FocusTrackingEngine(persistenceService: persistence)
        // engine picks up the open session as currentSession
        XCTAssertTrue(engine.isFocusing)

        let pastActivity = Activity(
            id: blockID,
            title: "Past",
            category: .work,
            startTime: Date().addingTimeInterval(-7200),
            duration: 3600
        )

        engine.closeOrphanedSessions(activities: [pastActivity])

        XCTAssertFalse(engine.isFocusing)
        XCTAssertNotNil(engine.sessions.first?.endDate)
    }

    func testTotalFocusTimeForBlock() {
        let blockID = UUID()
        let sessions = [
            FocusSession(blockID: blockID, startDate: Date().addingTimeInterval(-300), endDate: Date().addingTimeInterval(-200)),
            FocusSession(blockID: blockID, startDate: Date().addingTimeInterval(-100), endDate: Date()),
        ]
        let persistence = MockFocusPersistence()
        persistence.stored = sessions

        let engine = FocusTrackingEngine(persistenceService: persistence)
        let total = engine.totalFocusTime(for: blockID)
        XCTAssertEqual(total, 200, accuracy: 1)
    }
}
