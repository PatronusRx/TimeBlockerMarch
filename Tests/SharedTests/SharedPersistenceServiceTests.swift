import Shared
import XCTest

final class SharedPersistenceServiceTests: XCTestCase {
    func testSaveStoresActivitiesAndLastModified() {
        let suiteName = "group.com.timeblock.tests.\(UUID().uuidString)"
        guard let userDefaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Expected suite user defaults")
            return
        }

        let service = SharedPersistenceService(userDefaults: userDefaults)
        let timestamp = Date(timeIntervalSince1970: 1_234)
        let activities = [
            Activity(
                title: "Focus",
                category: .work,
                startTime: timestamp,
                duration: 1_800,
                updatedAt: timestamp
            )
        ]

        service.saveActivities(activities, lastModified: timestamp)

        XCTAssertEqual(service.loadActivities(), activities)
        XCTAssertEqual(service.lastModified(), timestamp)
    }
}
