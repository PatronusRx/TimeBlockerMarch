import Shared
import XCTest

final class AnalyticsServiceTests: XCTestCase {
    private let service = AnalyticsService()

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
