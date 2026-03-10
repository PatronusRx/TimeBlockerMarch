import Foundation

public struct Activity: Identifiable, Codable, Equatable {
    public enum Category: String, CaseIterable, Codable {
        case work
        case personal
        case health
        case learning
        case social
        case rest
        case other
    }

    public enum Recurrence: String, CaseIterable, Codable {
        case none
        case daily
        case weekdays
        case weekly
        case monthly
    }

    public var id: UUID
    public var userId: UUID?
    public var title: String
    public var category: Category
    public var startTime: Date
    public var duration: TimeInterval
    public var isCompleted: Bool
    public var updatedAt: Date
    public var recurrence: Recurrence

    public init(
        id: UUID = UUID(),
        userId: UUID? = nil,
        title: String,
        category: Category,
        startTime: Date,
        duration: TimeInterval,
        isCompleted: Bool = false,
        updatedAt: Date = Date(),
        recurrence: Recurrence = .none
    ) {
        self.id = id
        self.userId = userId
        self.title = title
        self.category = category
        self.startTime = startTime
        self.duration = duration
        self.isCompleted = isCompleted
        self.updatedAt = updatedAt
        self.recurrence = recurrence
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        userId = try container.decodeIfPresent(UUID.self, forKey: .userId)
        title = try container.decode(String.self, forKey: .title)
        category = try container.decode(Category.self, forKey: .category)
        startTime = try container.decode(Date.self, forKey: .startTime)
        duration = try container.decode(TimeInterval.self, forKey: .duration)
        isCompleted = try container.decode(Bool.self, forKey: .isCompleted)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        recurrence = try container.decodeIfPresent(Recurrence.self, forKey: .recurrence) ?? .none
    }

    public var endTime: Date {
        startTime.addingTimeInterval(duration)
    }

    public func overlaps(hour: Date) -> Bool {
        let calendar = Calendar.current
        let startOfHour = calendar.dateInterval(of: .hour, for: hour)?.start ?? hour
        let endOfHour = calendar.date(byAdding: .hour, value: 1, to: startOfHour) ?? startOfHour
        return startTime < endOfHour && endTime > startOfHour
    }
}
