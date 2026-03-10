import Shared
import XCTest

@MainActor
final class ScheduledBlockEngineTests: XCTestCase {
    private let calendar = Calendar.current

    private func makeActivity(title: String, hour: Int, durationHours: Int = 1, date: Date = Date()) -> Activity {
        let start = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: date)!
        return Activity(title: title, category: .work, startTime: start, duration: TimeInterval(durationHours * 3600))
    }

    func testEvaluateSetsActivePhaseWhenInBlock() {
        let engine = ScheduledBlockEngine()
        let now = Date()
        let hour = calendar.component(.hour, from: now)
        let activity = makeActivity(title: "Current", hour: hour, date: now)

        engine.configure(
            activitiesProvider: { [activity] },
            focusElapsedProvider: { 0 },
            isFocusingProvider: { false }
        )
        engine.evaluate()

        XCTAssertEqual(engine.blockState.phase, .active)
        XCTAssertEqual(engine.blockState.currentBlock?.title, "Current")
        XCTAssertGreaterThan(engine.blockState.remaining, 0)
    }

    func testEvaluateSetsIdlePhaseWhenNoBlock() {
        let engine = ScheduledBlockEngine()
        engine.configure(
            activitiesProvider: { [] },
            focusElapsedProvider: { 0 },
            isFocusingProvider: { false }
        )
        engine.evaluate()

        XCTAssertEqual(engine.blockState.phase, .idle)
        XCTAssertNil(engine.blockState.currentBlock)
    }

    func testOnBlockStartedCallback() {
        let engine = ScheduledBlockEngine()
        let now = Date()
        let hour = calendar.component(.hour, from: now)
        let activity = makeActivity(title: "Started", hour: hour, date: now)

        var startedBlock: Activity?
        engine.onBlockStarted = { block in
            startedBlock = block
        }
        engine.configure(
            activitiesProvider: { [activity] },
            focusElapsedProvider: { 0 },
            isFocusingProvider: { false }
        )
        engine.evaluate()

        XCTAssertEqual(startedBlock?.title, "Started")
    }

    func testFocusStatePassthrough() {
        let engine = ScheduledBlockEngine()
        let now = Date()
        let hour = calendar.component(.hour, from: now)
        let activity = makeActivity(title: "Focus", hour: hour, date: now)

        engine.configure(
            activitiesProvider: { [activity] },
            focusElapsedProvider: { 42 },
            isFocusingProvider: { true }
        )
        engine.evaluate()

        XCTAssertTrue(engine.blockState.isFocusing)
        XCTAssertEqual(engine.blockState.focusElapsed, 42)
    }
}
