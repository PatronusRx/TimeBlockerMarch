import Shared
import SwiftUI

@main
struct TimeBlockWatchApp: App {
    @StateObject private var manager: WatchTimeBlockManager

    init() {
        let persistenceService = SharedPersistenceService()
        _manager = StateObject(
            wrappedValue: WatchTimeBlockManager(persistenceService: persistenceService, timerEngine: DualTimerEngine())
        )
    }

    var body: some Scene {
        WindowGroup {
            WatchTimeBlockRootView(manager: manager)
        }
    }
}
