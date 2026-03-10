import Shared
import XCTest

final class FocusCalculatorTests: XCTestCase {
    func testTotalFocusTimeForBlock() {
        let blockID = UUID()
        let sessions = [
            FocusSession(blockID: blockID, startDate: Date().addingTimeInterval(-300), endDate: Date().addingTimeInterval(-200)),
            FocusSession(blockID: blockID, startDate: Date().addingTimeInterval(-100), endDate: Date()),
            FocusSession(blockID: UUID(), startDate: Date().addingTimeInterval(-50), endDate: Date()),
        ]

        let total = FocusCalculator.totalFocusTime(for: blockID, sessions: sessions)
        XCTAssertEqual(total, 200, accuracy: 1)
    }

    func testTotalFocusTimeForDate() {
        let today = Date()
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: today)!
        let sessions = [
            FocusSession(blockID: UUID(), startDate: today.addingTimeInterval(-300), endDate: today.addingTimeInterval(-200)),
            FocusSession(blockID: UUID(), startDate: yesterday.addingTimeInterval(-300), endDate: yesterday.addingTimeInterval(-100)),
        ]

        let total = FocusCalculator.totalFocusTime(for: today, sessions: sessions)
        XCTAssertEqual(total, 100, accuracy: 1)
    }

    func testTotalFocusTimeForCategory() {
        let workID = UUID()
        let restID = UUID()
        let activities = [
            Activity(id: workID, title: "Code", category: .work, startTime: Date(), duration: 3600),
            Activity(id: restID, title: "Break", category: .rest, startTime: Date(), duration: 1800),
        ]
        let sessions = [
            FocusSession(blockID: workID, startDate: Date().addingTimeInterval(-600), endDate: Date()),
            FocusSession(blockID: restID, startDate: Date().addingTimeInterval(-300), endDate: Date()),
        ]

        let workTotal = FocusCalculator.totalFocusTime(for: .work, sessions: sessions, activities: activities)
        XCTAssertEqual(workTotal, 600, accuracy: 1)

        let restTotal = FocusCalculator.totalFocusTime(for: .rest, sessions: sessions, activities: activities)
        XCTAssertEqual(restTotal, 300, accuracy: 1)
    }

    func testOrphanedSessions() {
        let blockID = UUID()
        let pastActivity = Activity(
            id: blockID,
            title: "Past",
            category: .work,
            startTime: Date().addingTimeInterval(-7200),
            duration: 3600
        )
        let openSession = FocusSession(
            blockID: blockID,
            startDate: Date().addingTimeInterval(-5000),
            endDate: nil
        )
        let closedSession = FocusSession(
            blockID: blockID,
            startDate: Date().addingTimeInterval(-6000),
            endDate: Date().addingTimeInterval(-5500)
        )

        let orphans = FocusCalculator.orphanedSessions(
            [openSession, closedSession],
            activities: [pastActivity],
            at: Date()
        )

        XCTAssertEqual(orphans.count, 1)
        XCTAssertEqual(orphans.first?.id, openSession.id)
    }
}
