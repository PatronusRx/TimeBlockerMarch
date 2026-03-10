import Shared
import XCTest

final class BlockResolverTests: XCTestCase {
    private let calendar = Calendar.current

    private func makeActivity(
        title: String,
        hour: Int,
        durationHours: Int = 1,
        date: Date = Date()
    ) -> Activity {
        let start = calendar.date(
            bySettingHour: hour, minute: 0, second: 0, of: date
        )!
        return Activity(
            title: title,
            category: .work,
            startTime: start,
            duration: TimeInterval(durationHours * 3600)
        )
    }

    func testCurrentBlockReturnsMatchingActivity() {
        let today = Date()
        let a = makeActivity(title: "Morning", hour: 9, date: today)
        let b = makeActivity(title: "Afternoon", hour: 14, date: today)

        let at930 = calendar.date(bySettingHour: 9, minute: 30, second: 0, of: today)!
        let result = BlockResolver.currentBlock(at: at930, from: [a, b])
        XCTAssertEqual(result?.title, "Morning")
    }

    func testCurrentBlockReturnsNilOutsideRange() {
        let today = Date()
        let a = makeActivity(title: "Morning", hour: 9, date: today)

        let at1100 = calendar.date(bySettingHour: 11, minute: 0, second: 0, of: today)!
        let result = BlockResolver.currentBlock(at: at1100, from: [a])
        XCTAssertNil(result)
    }

    func testNextBlockAfterReturnsFollowing() {
        let today = Date()
        let a = makeActivity(title: "Morning", hour: 9, date: today)
        let b = makeActivity(title: "Afternoon", hour: 10, date: today)

        let next = BlockResolver.nextBlock(after: a, from: [a, b])
        XCTAssertEqual(next?.title, "Afternoon")
    }

    func testDetectTransitionFromNilToBlock() {
        let today = Date()
        let a = makeActivity(title: "Morning", hour: 9, date: today)
        let at930 = calendar.date(bySettingHour: 9, minute: 30, second: 0, of: today)!

        let transition = BlockResolver.detectTransition(previousBlock: nil, at: at930, from: [a])
        if case .started(let block) = transition {
            XCTAssertEqual(block.title, "Morning")
        } else {
            XCTFail("Expected .started transition, got \(transition)")
        }
    }

    func testDetectTransitionBlockEnded() {
        let today = Date()
        let a = makeActivity(title: "Morning", hour: 9, date: today)
        let at1100 = calendar.date(bySettingHour: 11, minute: 0, second: 0, of: today)!

        let transition = BlockResolver.detectTransition(previousBlock: a, at: at1100, from: [a])
        if case .ended(let block) = transition {
            XCTAssertEqual(block.title, "Morning")
        } else {
            XCTFail("Expected .ended transition, got \(transition)")
        }
    }

    func testDetectTransitionBetweenBlocks() {
        let today = Date()
        let a = makeActivity(title: "Morning", hour: 9, date: today)
        let b = makeActivity(title: "Afternoon", hour: 10, date: today)
        let at1030 = calendar.date(bySettingHour: 10, minute: 30, second: 0, of: today)!

        let transition = BlockResolver.detectTransition(previousBlock: a, at: at1030, from: [a, b])
        if case .transitioned(let from, let to) = transition {
            XCTAssertEqual(from.title, "Morning")
            XCTAssertEqual(to.title, "Afternoon")
        } else {
            XCTFail("Expected .transitioned, got \(transition)")
        }
    }
}
