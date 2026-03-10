import Foundation

public enum FocusCalculator {
    /// Total focus time for sessions belonging to a specific block.
    public static func totalFocusTime(for blockID: UUID, sessions: [FocusSession]) -> TimeInterval {
        sessions
            .filter { $0.blockID == blockID }
            .reduce(0) { $0 + $1.elapsed }
    }

    /// Total focus time for all sessions on a given date.
    public static func totalFocusTime(for date: Date, sessions: [FocusSession]) -> TimeInterval {
        let calendar = Calendar.current
        return sessions
            .filter { calendar.isDate($0.startDate, inSameDayAs: date) }
            .reduce(0) { $0 + $1.elapsed }
    }

    /// Total focus time for sessions whose block matches activities of the given category.
    public static func totalFocusTime(
        for category: Activity.Category,
        sessions: [FocusSession],
        activities: [Activity]
    ) -> TimeInterval {
        let categoryBlockIDs = Set(activities.filter { $0.category == category }.map(\.id))
        return sessions
            .filter { categoryBlockIDs.contains($0.blockID) }
            .reduce(0) { $0 + $1.elapsed }
    }

    /// Returns sessions that are still open (no endDate) and whose block has ended.
    public static func orphanedSessions(
        _ sessions: [FocusSession],
        activities: [Activity],
        at date: Date
    ) -> [FocusSession] {
        sessions.filter { session in
            guard session.isOpen else { return false }
            // Find the activity this session belongs to
            guard let activity = activities.first(where: { $0.id == session.blockID }) else {
                // Activity deleted — session is orphaned
                return true
            }
            // If the block's end time has passed, it's orphaned
            return date >= activity.endTime
        }
    }
}
