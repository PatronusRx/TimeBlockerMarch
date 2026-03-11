import Shared
import XCTest

final class AnalyticsServiceTests: XCTestCase {
    private let service = AnalyticsService()

    func testTotalTimeByCategoryUsesElapsedTime() {
        let calendar = Calendar(identifier: .gregorian)
        let now = calendar.date(from: DateComponents(year: 2026, month: 3, day: 9, hour: 9))!
        
        let workActivity = Activity(id: UUID(), title: "Work", category: .work, startTime: now, duration: 300, isCompleted: true)
        let personalActivity = Activity(id: UUID(), title: "Personal", category: .personal, startTime: now.addingTimeInterval(3600), duration: 600, isCompleted: true)
        
        // Focus sessions with actual elapsed time (different from scheduled)
        let workSession = FocusSession(blockID: workActivity.id, startDate: now, endDate: now.addingTimeInterval(400)) // 400 seconds elapsed, not 300 scheduled
        let personalSession = FocusSession(blockID: personalActivity.id, startDate: now.addingTimeInterval(3600), endDate: now.addingTimeInterval(3600 + 500)) // 500 seconds elapsed, not 600 scheduled
        
        let totals = service.totalTimeByCategory(activities: [workActivity, personalActivity], focusSessions: [workSession, personalSession])
        
        XCTAssertEqual(totals[.work], 400) // Should use elapsed time, not scheduled 300
        XCTAssertEqual(totals[.personal], 500) // Should use elapsed time, not scheduled 600
    }

    func testTotalFocusedTimeToday() {
        let calendar = Calendar(identifier: .gregorian)
        let today = calendar.date(from: DateComponents(year: 2026, month: 3, day: 10))!
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        
        let todaySessions = [
            FocusSession(blockID: UUID(), startDate: today.addingTimeInterval(3600), endDate: today.addingTimeInterval(5400)),
            FocusSession(blockID: UUID(), startDate: today.addingTimeInterval(7200), endDate: today.addingTimeInterval(9000))
        ]
        let yesterdaySessions = [
            FocusSession(blockID: UUID(), startDate: yesterday.addingTimeInterval(3600), endDate: yesterday.addingTimeInterval(5400))
        ]
        
        let totalToday = service.totalFocusedTimeToday(focusSessions: todaySessions + yesterdaySessions)
        
        // Today: 1800 + 1800 = 3600 seconds
        XCTAssertEqual(totalToday, 3600)
    }

    func testPlannedVsActualDelta() {
        let calendar = Calendar(identifier: .gregorian)
        let today = calendar.date(from: DateComponents(year: 2026, month: 3, day: 10))!
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        
        let activity1 = Activity(id: UUID(), title: "Work", category: .work, startTime: today, duration: 3600, isCompleted: true) // 1 hour planned
        let activity2 = Activity(id: UUID(), title: "Break", category: .rest, startTime: today.addingTimeInterval(7200), duration: 1800, isCompleted: true) // 30 min planned
        let yesterdayActivity = Activity(id: UUID(), title: "Old", category: .personal, startTime: yesterday, duration: 600, isCompleted: true)
        
        let session1 = FocusSession(blockID: activity1.id, startDate: today, endDate: today.addingTimeInterval(4200)) // 70 min actual
        let session2 = FocusSession(blockID: activity2.id, startDate: today.addingTimeInterval(7200), endDate: today.addingTimeInterval(8400)) // 20 min actual
        let yesterdaySession = FocusSession(blockID: yesterdayActivity.id, startDate: yesterday, endDate: yesterday.addingTimeInterval(700))
        
        let delta = service.plannedVsActualDelta(activities: [activity1, activity2, yesterdayActivity], focusSessions: [session1, session2, yesterdaySession])
        
        XCTAssertEqual(delta.planned, 5400) // 1 hour + 30 min = 5400 seconds
        XCTAssertEqual(delta.actual, 6600) // 70 min + 20 min = 5400 + 1200 = 6600 seconds
        XCTAssertEqual(delta.delta, 1200) // 6600 - 5400 = 1200 seconds
    }

    func testCompletionRateUsesCompletedActivities() {
        let activities = [
            Activity(title: "A", category: .work, startTime: .now, duration: 60, isCompleted: true),
            Activity(title: "B", category: .rest, startTime: .now, duration: 60, isCompleted: false)
        ]

        XCTAssertEqual(service.completionRate(activities: activities), 0.5)
    }

    func testDailyTotalsGroupsByStartOfDay() {
        let calendar = Calendar(identifier: .gregorian)
        let day = calendar.date(from: DateComponents(year: 2026, month: 3, day: 9, hour: 9))!
        let activities = [
            Activity(title: "A", category: .work, startTime: day, duration: 600),
            Activity(title: "B", category: .learning, startTime: day.addingTimeInterval(3600), duration: 1200)
        ]

        let totals = service.dailyTotals(activities: activities)

        XCTAssertEqual(totals[calendar.startOfDay(for: day)], 1800)
    }
}
