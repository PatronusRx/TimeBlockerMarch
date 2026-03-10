import Foundation

public enum BlockResolver {
    /// Returns the activity whose time range contains `date`, if any.
    public static func currentBlock(at date: Date, from activities: [Activity]) -> Activity? {
        let todayActivities = RecurrenceService.activitiesForDate(date, from: activities)
        return todayActivities.first { activity in
            date >= activity.startTime && date < activity.endTime
        }
    }

    /// Returns the next activity starting after the end of `block`, on the same day.
    public static func nextBlock(after block: Activity, from activities: [Activity]) -> Activity? {
        let todayActivities = RecurrenceService.activitiesForDate(block.endTime, from: activities)
        return todayActivities
            .filter { $0.id != block.id && $0.startTime >= block.endTime }
            .sorted(by: { $0.startTime < $1.startTime })
            .first
    }

    /// Detects when the block at `date` differs from `previousBlock`.
    /// Returns a transition describing what happened.
    public static func detectTransition(
        previousBlock: Activity?,
        at date: Date,
        from activities: [Activity]
    ) -> BlockTransition {
        let current = currentBlock(at: date, from: activities)

        switch (previousBlock, current) {
        case (nil, nil):
            return .none
        case (nil, .some(let block)):
            return .started(block)
        case (.some(let old), nil):
            return .ended(old)
        case (.some(let old), .some(let new)):
            if old.id == new.id {
                return .none
            }
            return .transitioned(from: old, to: new)
        }
    }
}

public enum BlockTransition: Equatable {
    case none
    case started(Activity)
    case ended(Activity)
    case transitioned(from: Activity, to: Activity)
}
