import Foundation

public struct FocusSession: Identifiable, Codable, Equatable {
    public var id: UUID
    public var blockID: UUID
    public var startDate: Date
    public var endDate: Date?

    public init(
        id: UUID = UUID(),
        blockID: UUID,
        startDate: Date = Date(),
        endDate: Date? = nil
    ) {
        self.id = id
        self.blockID = blockID
        self.startDate = startDate
        self.endDate = endDate
    }

    public var isOpen: Bool {
        endDate == nil
    }

    public var elapsed: TimeInterval {
        let end = endDate ?? Date()
        return max(end.timeIntervalSince(startDate), 0)
    }
}
