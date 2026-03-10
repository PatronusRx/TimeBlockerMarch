import Foundation

public struct AppSettings: Codable, Equatable {
    public var autoStartNextBlock: Bool
    public var requireManualAcknowledge: Bool
    public var watchHapticIntensity: Int

    public init(
        autoStartNextBlock: Bool = false,
        requireManualAcknowledge: Bool = true,
        watchHapticIntensity: Int = 1
    ) {
        self.autoStartNextBlock = autoStartNextBlock
        self.requireManualAcknowledge = requireManualAcknowledge
        self.watchHapticIntensity = watchHapticIntensity
    }
}
