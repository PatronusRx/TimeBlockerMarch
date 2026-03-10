import Foundation

public enum BlockPhase: Equatable, Sendable {
    case idle
    case active
    case ended
}

public struct BlockState: Equatable {
    public var currentBlock: Activity?
    public var phase: BlockPhase
    public var remaining: TimeInterval
    public var focusElapsed: TimeInterval
    public var isFocusing: Bool

    public init(
        currentBlock: Activity? = nil,
        phase: BlockPhase = .idle,
        remaining: TimeInterval = 0,
        focusElapsed: TimeInterval = 0,
        isFocusing: Bool = false
    ) {
        self.currentBlock = currentBlock
        self.phase = phase
        self.remaining = remaining
        self.focusElapsed = focusElapsed
        self.isFocusing = isFocusing
    }
}
