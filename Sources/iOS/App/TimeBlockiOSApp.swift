import Shared
import SwiftUI

@main
struct TimeBlockiOSApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var manager: TimeBlockManager

    init() {
        let persistenceService = SharedPersistenceService()
        _manager = StateObject(
            wrappedValue: TimeBlockManager(persistenceService: persistenceService, timerEngine: DualTimerEngine())
        )
    }

    var body: some Scene {
        WindowGroup {
            TimeBlockRootView(manager: manager)
                .task {
                    AlarmService.shared.requestPermission()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        manager.blockEngine.evaluate()
                        manager.focusEngine.closeOrphanedSessions(
                            activities: manager.activities
                        )
                    }
                }
        }
    }
}
