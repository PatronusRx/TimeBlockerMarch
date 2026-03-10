import Foundation

@MainActor
public final class ScheduledBlockEngine: ObservableObject {
    @Published public private(set) var blockState = BlockState()

    public var onBlockStarted: ((Activity) -> Void)?
    public var onBlockEnded: ((Activity) -> Void)?
    public var onBlockTransition: ((Activity, Activity) -> Void)?

    private var timer: Timer?
    private var previousBlock: Activity?
    private var activitiesProvider: () -> [Activity] = { [] }
    private var focusElapsedProvider: () -> TimeInterval = { 0 }
    private var isFocusingProvider: () -> Bool = { false }

    /// Tracks whether onBlockEnded has already fired for the current gap.
    private var endedFiredForPreviousBlock: UUID?

    public init() {}

    public func configure(
        activitiesProvider: @escaping () -> [Activity],
        focusElapsedProvider: @escaping () -> TimeInterval,
        isFocusingProvider: @escaping () -> Bool
    ) {
        self.activitiesProvider = activitiesProvider
        self.focusElapsedProvider = focusElapsedProvider
        self.isFocusingProvider = isFocusingProvider
    }

    public func start() {
        stop()
        evaluate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.evaluate()
            }
        }
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
    }

    public func acknowledgeEndedState() {
        endedFiredForPreviousBlock = nil
        if blockState.currentBlock == nil {
            blockState.phase = .idle
        }
    }

    public func evaluate() {
        let now = Date()
        let activities = activitiesProvider()
        let current = BlockResolver.currentBlock(at: now, from: activities)
        let transition = BlockResolver.detectTransition(
            previousBlock: previousBlock,
            at: now,
            from: activities
        )

        // Fire exactly-once callbacks
        switch transition {
        case .started(let block):
            endedFiredForPreviousBlock = nil
            onBlockStarted?(block)
        case .ended(let block):
            if endedFiredForPreviousBlock != block.id {
                endedFiredForPreviousBlock = block.id
                onBlockEnded?(block)
            }
        case .transitioned(let from, let to):
            endedFiredForPreviousBlock = nil
            onBlockTransition?(from, to)
        case .none:
            break
        }

        previousBlock = current

        // Compute remaining
        let remaining: TimeInterval
        if let current {
            remaining = max(current.endTime.timeIntervalSince(now), 0)
        } else {
            remaining = 0
        }

        blockState = BlockState(
            currentBlock: current,
            phase: current != nil ? .active : (endedFiredForPreviousBlock != nil ? .ended : .idle),
            remaining: remaining,
            focusElapsed: focusElapsedProvider(),
            isFocusing: isFocusingProvider()
        )
    }
}
