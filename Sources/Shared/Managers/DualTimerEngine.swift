import Combine
import Foundation

@MainActor
public final class DualTimerEngine: ObservableObject {
    @Published public private(set) var elapsedTime: TimeInterval = 0
    @Published public private(set) var remainingTime: TimeInterval = 0
    @Published public private(set) var isRunning = false
    @Published public private(set) var isPaused = false

    private let stateQueue = DispatchQueue(label: "com.timeblock.dualtimer.state")
    private let timerQueue = DispatchQueue(label: "com.timeblock.dualtimer.timer", qos: .userInitiated)

    private var timer: DispatchSourceTimer?
    private var state = State()

    public init() {}

    deinit {
        // timer is managed through stateQueue, safe to access via queue sync in deinit
        let t = timer
        t?.setEventHandler {}
        t?.cancel()
    }

    public func start(startDate: Date, duration: TimeInterval) {
        stateQueue.sync {
            stopLocked(resetPublishedValues: false)
            state = State(
                startDate: startDate,
                duration: max(duration, 0),
                accumulatedElapsed: 0,
                pauseDate: nil
            )
            publishValues(elapsed: 0, remaining: max(duration, 0), isRunning: true, isPaused: false)
            startTimerLocked()
        }
    }

    public func pause() {
        stateQueue.sync {
            guard state.startDate != nil, state.pauseDate == nil else {
                return
            }

            let now = Date()
            let elapsed = currentElapsed(at: now)
            state.accumulatedElapsed = elapsed
            state.pauseDate = now
            stopTimerLocked()
            publishValues(
                elapsed: elapsed,
                remaining: max(state.duration - elapsed, 0),
                isRunning: false,
                isPaused: true
            )
        }
    }

    public func resume() {
        stateQueue.sync {
            guard state.startDate != nil, state.pauseDate != nil else {
                return
            }

            state.pauseDate = nil
            state.startDate = Date()
            publishValues(
                elapsed: state.accumulatedElapsed,
                remaining: max(state.duration - state.accumulatedElapsed, 0),
                isRunning: true,
                isPaused: false
            )
            startTimerLocked()
        }
    }

    public func stop() {
        stateQueue.sync {
            stopLocked(resetPublishedValues: true)
        }
    }

    private func startTimerLocked() {
        guard timer == nil else {
            return
        }

        let newTimer = DispatchSource.makeTimerSource(queue: timerQueue)
        newTimer.schedule(deadline: .now() + 1, repeating: 1)
        newTimer.setEventHandler { [weak self] in
            self?.handleTick()
        }
        timer = newTimer
        newTimer.resume()
    }

    private func stopTimerLocked() {
        guard let timer else {
            return
        }

        timer.setEventHandler {}
        timer.cancel()
        self.timer = nil
    }

    private func stopLocked(resetPublishedValues: Bool) {
        stopTimerLocked()
        state = State()
        if resetPublishedValues {
            publishValues(elapsed: 0, remaining: 0, isRunning: false, isPaused: false)
        } else {
            publishValues(elapsed: elapsedTime, remaining: remainingTime, isRunning: false, isPaused: false)
        }
    }

    private func handleTick() {
        stateQueue.sync {
            guard state.startDate != nil, state.pauseDate == nil else {
                return
            }

            let now = Date()
            let elapsed = min(currentElapsed(at: now), state.duration)
            let remaining = max(state.duration - elapsed, 0)
            let finished = remaining <= 0

            if finished {
                stopTimerLocked()
                state.accumulatedElapsed = state.duration
                state.pauseDate = now
            }

            publishValues(
                elapsed: elapsed,
                remaining: remaining,
                isRunning: !finished,
                isPaused: false
            )
        }
    }

    private func currentElapsed(at date: Date) -> TimeInterval {
        guard let startDate = state.startDate else {
            return 0
        }

        return min(max(state.accumulatedElapsed + date.timeIntervalSince(startDate), 0), state.duration)
    }

    private func publishValues(
        elapsed: TimeInterval,
        remaining: TimeInterval,
        isRunning: Bool,
        isPaused: Bool
    ) {
        Task { @MainActor [elapsed, remaining, isRunning, isPaused] in
            self.elapsedTime = elapsed
            self.remainingTime = remaining
            self.isRunning = isRunning
            self.isPaused = isPaused
        }
    }
}

private struct State {
    var startDate: Date?
    var duration: TimeInterval = 0
    var accumulatedElapsed: TimeInterval = 0
    var pauseDate: Date?
}
