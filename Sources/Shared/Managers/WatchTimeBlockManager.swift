import Foundation

@MainActor
public final class WatchTimeBlockManager: TimeBlockManager {
    private let pollQueue = DispatchQueue(label: "com.timeblock.watch.poll", qos: .utility)
    private var pollTimer: DispatchSourceTimer?
    private var observedLastModified: Date?

    public convenience init() {
        self.init(
            persistenceService: SharedPersistenceService(),
            timerEngine: DualTimerEngine()
        )
    }

    public override init(
        persistenceService: ActivityPersisting,
        timerEngine: DualTimerEngine
    ) {
        super.init(persistenceService: persistenceService, timerEngine: timerEngine)
        observedLastModified = persistenceService.lastModified()
        startPolling()
    }

    deinit {
        pollTimer?.setEventHandler {}
        pollTimer?.cancel()
    }

    private func startPolling() {
        guard pollTimer == nil else {
            return
        }

        let timer = DispatchSource.makeTimerSource(queue: pollQueue)
        timer.schedule(deadline: .now() + 2, repeating: 2)
        timer.setEventHandler { [weak self] in
            Task { @MainActor [weak self] in
                self?.pollForChanges()
            }
        }
        pollTimer = timer
        timer.resume()
    }

    private func pollForChanges() {
        let latest = persistenceService.lastModified()
        guard latest != observedLastModified else {
            return
        }

        observedLastModified = latest
        reloadActivitiesFromPersistence()
        blockEngine.evaluate()
    }

    public override func addActivity(_ activity: Activity) {
        super.addActivity(activity)
        observedLastModified = persistenceService.lastModified()
    }

    public override func startActivity(_ activity: Activity) {
        super.startActivity(activity)
        observedLastModified = persistenceService.lastModified()
    }

    public override func markComplete(_ activity: Activity) {
        super.markComplete(activity)
        observedLastModified = persistenceService.lastModified()
    }

    public override func stopActivity() {
        super.stopActivity()
        observedLastModified = persistenceService.lastModified()
    }

    public override func pauseActivity() {
        super.pauseActivity()
        observedLastModified = persistenceService.lastModified()
    }

    public override func startFocus() {
        super.startFocus()
        observedLastModified = persistenceService.lastModified()
    }

    public override func pauseFocus() {
        super.pauseFocus()
        observedLastModified = persistenceService.lastModified()
    }
}
