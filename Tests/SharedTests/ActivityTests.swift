import Shared
import XCTest

final class ActivityTests: XCTestCase {
    func testEndTimeUsesDuration() {
        let startTime = Date(timeIntervalSince1970: 1_000)
        let activity = Activity(
            title: "Focus",
            category: .work,
            startTime: startTime,
            duration: 1800
        )

        XCTAssertEqual(activity.endTime, startTime.addingTimeInterval(1800))
    }

    func testOverlapsHourReturnsTrueWhenActivityTouchesHourWindow() {
        let calendar = Calendar(identifier: .gregorian)
        let hour = calendar.date(from: DateComponents(year: 2026, month: 3, day: 9, hour: 10))!
        let startTime = calendar.date(from: DateComponents(year: 2026, month: 3, day: 9, hour: 10, minute: 30))!
        let activity = Activity(
            title: "Study",
            category: .learning,
            startTime: startTime,
            duration: 1800
        )

        XCTAssertTrue(activity.overlaps(hour: hour))
    }
}
