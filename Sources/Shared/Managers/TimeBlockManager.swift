import Foundation
import Combine

@MainActor
open class TimeBlockManager: ObservableObject {
    @Published public var activities: [Activity] = [] {
        didSet {
            persistActivities()
        }
    }

    @Published public var activeActivity: Activity?
    @Published public private(set) var blockState = BlockState()
    @Published public var settings: AppSettings
    @Published public var selectedDate: Date = Date()

    public var activitiesForSelectedDate: [Activity] {
        RecurrenceService.activitiesForDate(selectedDate, from: activities)
    }

    public func currentScheduledActivity(at date: Date) -> Activity? {
        let todayActivities = RecurrenceService.activitiesForDate(date, from: activities)
        return todayActivities.first { activity in
            date >= activity.startTime && date < activity.endTime
        }
    }

    public let persistenceService: ActivityPersisting
    public let blockEngine: ScheduledBlockEngine
    public let focusEngine: FocusTrackingEngine
    private let settingsService: SettingsPersisting?
    private var cancellables = Set<AnyCancellable>()
    private var isReloadingFromPersistence = false

    // MARK: - Backward compatibility (kept for WatchTimeBlockManager / DualTimerEngine references)

    /// Deprecated: kept for backward compatibility. Use blockEngine/focusEngine instead.
    public let timerEngine: DualTimerEngine

    /// Deprecated: forwarded from focusEngine state.
    public var isPaused: Bool { !focusEngine.isFocusing && focusEngine.sessions.contains(where: { !$0.isOpen && $0.blockID == blockState.currentBlock?.id }) }
    public var isTimerRunning: Bool { focusEngine.isFocusing }
    public var elapsedTime: TimeInterval { focusEngine.currentFocusElapsed }
    public var remainingTime: TimeInterval { blockState.remaining }

    public convenience init() {
        let persistence = SharedPersistenceService()
        self.init(
            persistenceService: persistence,
            timerEngine: DualTimerEngine()
        )
    }

    public init(
        persistenceService: ActivityPersisting,
        timerEngine: DualTimerEngine
    ) {
        self.persistenceService = persistenceService
        self.timerEngine = timerEngine

        let focusPersistence: FocusSessionPersisting
        let settingsPersistence: SettingsPersisting?
        if let shared = persistenceService as? SharedPersistenceService {
            focusPersistence = shared
            settingsPersistence = shared
        } else {
            // For tests or custom persistence, create a default
            let fallback = SharedPersistenceService()
            focusPersistence = fallback
            settingsPersistence = fallback
        }

        self.focusEngine = FocusTrackingEngine(persistenceService: focusPersistence)
        self.blockEngine = ScheduledBlockEngine()
        self.settingsService = settingsPersistence
        self.settings = settingsPersistence?.loadSettings() ?? AppSettings()

        reloadActivitiesFromPersistence()
        wireEngines()
        blockEngine.start()
    }

    // MARK: - New API

    open func startFocus() {
        guard let block = blockState.currentBlock else { return }
        focusEngine.startFocus(blockID: block.id)
        activeActivity = block
        blockEngine.evaluate()
    }

    open func pauseFocus() {
        focusEngine.pauseFocus()
        blockEngine.evaluate()
    }

    open func acknowledgeBlockEnd() {
        blockEngine.acknowledgeEndedState()
        // Dismiss alarm state — blockEngine will naturally move to idle/next
        blockEngine.evaluate()

        // If auto-start is enabled and there's a next block, start focus
        if settings.autoStartNextBlock, let current = blockState.currentBlock {
            focusEngine.startFocus(blockID: current.id)
            activeActivity = current
        }
    }

    // MARK: - Kept API (backward compat)

    open func startActivity(_ activity: Activity) {
        var updatedActivity = activity
        updatedActivity.isCompleted = false
        updatedActivity.updatedAt = Date()
        upsert(updatedActivity)
        activeActivity = updatedActivity

        // Start focus on this activity's block
        focusEngine.startFocus(blockID: updatedActivity.id)
        blockEngine.evaluate()
    }

    open func pauseActivity() {
        focusEngine.pauseFocus()
        if let activity = activeActivity {
            updateActivityTimestamp(for: activity.id, at: Date())
        }
        blockEngine.evaluate()
    }

    open func stopActivity() {
        focusEngine.forceEndFocus()

        if let activity = activeActivity {
            updateActivityTimestamp(for: activity.id, at: Date())
        }

        activeActivity = nil
        blockEngine.evaluate()
    }

    open func markComplete(_ activity: Activity) {
        let now = Date()
        if activeActivity?.id == activity.id {
            stopActivity()
        }

        guard let index = activities.firstIndex(where: { $0.id == activity.id }) else {
            return
        }

        activities[index].isCompleted = true
        activities[index].updatedAt = now
    }

    open func addActivity(_ activity: Activity) {
        var updatedActivity = activity
        updatedActivity.updatedAt = Date()
        upsert(updatedActivity)
    }

    public func startNextActivity() {
        guard let activity = activities.first(where: { !$0.isCompleted }) else {
            return
        }
        startActivity(activity)
    }

    public func reloadActivitiesFromPersistence() {
        let loadedActivities = persistenceService.loadActivities().sorted { $0.startTime < $1.startTime }
        isReloadingFromPersistence = true
        activities = loadedActivities
        isReloadingFromPersistence = false

        if let activeID = activeActivity?.id {
            activeActivity = loadedActivities.first(where: { $0.id == activeID })
        }
    }

    // MARK: - Engine Wiring

    private func wireEngines() {
        blockEngine.configure(
            activitiesProvider: { [weak self] in
                self?.activities ?? []
            },
            focusElapsedProvider: { [weak self] in
                guard let self else { return 0 }
                // Sum ALL sessions for the current block (closed + open), so elapsed
                // persists across pause/resume and doesn't reset to 0 when paused.
                let current = BlockResolver.currentBlock(at: Date(), from: self.activities)
                guard let blockID = current?.id else { return 0 }
                return self.focusEngine.totalFocusTime(for: blockID)
            },
            isFocusingProvider: { [weak self] in
                self?.focusEngine.isFocusing ?? false
            }
        )

        blockEngine.onBlockEnded = { [weak self] block in
            guard let self else { return }
            self.focusEngine.forceEndFocus(at: block.endTime)
            AlarmService.shared.scheduleBlockEndNotification(for: block, nextTitle: nil)
            self.markComplete(block)
        }

        blockEngine.onBlockStarted = { [weak self] block in
            guard let self else { return }
            if self.settings.autoStartNextBlock {
                self.focusEngine.startFocus(blockID: block.id)
                self.activeActivity = block
            }
            // Schedule notification for when this block ends
            AlarmService.shared.scheduleBlockEndNotification(for: block, nextTitle: nil)
        }

        blockEngine.onBlockTransition = { [weak self] from, to in
            guard let self else { return }
            self.focusEngine.forceEndFocus(at: from.endTime)
            self.markComplete(from)
            AlarmService.shared.scheduleBlockEndNotification(for: to, nextTitle: nil)
            if self.settings.autoStartNextBlock {
                self.focusEngine.startFocus(blockID: to.id)
                self.activeActivity = to
            }
        }

        // Forward blockEngine state
        blockEngine.$blockState
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                self?.blockState = state
            }
            .store(in: &cancellables)

        // Re-evaluate when focus state changes
        focusEngine.$currentSession
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.blockEngine.evaluate()
            }
            .store(in: &cancellables)
    }

    // MARK: - Private

    private func persistActivities() {
        guard !isReloadingFromPersistence else {
            return
        }

        let lastModified = activities.map(\.updatedAt).max() ?? Date()
        persistenceService.saveActivities(activities, lastModified: lastModified)
    }

    private func upsert(_ activity: Activity) {
        if let index = activities.firstIndex(where: { $0.id == activity.id }) {
            activities[index] = activity
        } else {
            activities.append(activity)
            activities.sort { $0.startTime < $1.startTime }
        }
    }

    private func updateActivityTimestamp(for id: UUID, at date: Date) {
        guard let index = activities.firstIndex(where: { $0.id == id }) else {
            return
        }

        activities[index].updatedAt = date

        if activeActivity?.id == id {
            activeActivity = activities[index]
        }
    }
}
