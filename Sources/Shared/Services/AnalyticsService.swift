import Foundation

public struct AnalyticsService {
    public init() {}

    public func totalTimeByCategory(activities: [Activity], focusSessions: [FocusSession]) -> [Activity.Category: TimeInterval] {
        var result: [Activity.Category: TimeInterval] = [:]
        
        // For each focus session, find its activity and add elapsed time to the category
        for session in focusSessions {
            if let activity = activities.first(where: { $0.id == session.blockID }) {
                result[activity.category, default: 0] += session.elapsed
            }
        }
        
        return result
    }

    public func completionRate(activities: [Activity]) -> Double {
        guard !activities.isEmpty else {
            return 0
        }

        let completed = activities.filter(\.isCompleted).count
        return Double(completed) / Double(activities.count)
    }

    public func currentStreak(activities: [Activity]) -> Int {
        let calendar = Calendar.current
        let completedDays = Set(
            activities
                .filter(\.isCompleted)
                .map { calendar.startOfDay(for: $0.startTime) }
        )

        guard !completedDays.isEmpty else {
            return 0
        }

        var streak = 0
        var day = calendar.startOfDay(for: Date())

        while completedDays.contains(day) {
            streak += 1
            guard let previousDay = calendar.date(byAdding: .day, value: -1, to: day) else {
                break
            }
            day = previousDay
        }

        return streak
    }

    public func dailyTotals(activities: [Activity]) -> [Date: TimeInterval] {
        let calendar = Calendar.current
        return activities.reduce(into: [:]) { result, activity in
            let day = calendar.startOfDay(for: activity.startTime)
            result[day, default: 0] += activity.duration
        }
    }

    public func totalFocusedTimeToday(focusSessions: [FocusSession]) -> TimeInterval {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return focusSessions
            .filter { session in
                calendar.startOfDay(for: session.startDate) == today
            }
            .reduce(0) { $0 + $1.elapsed }
    }

    public func plannedVsActualDelta(activities: [Activity], focusSessions: [FocusSession]) -> (planned: TimeInterval, actual: TimeInterval, delta: TimeInterval) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // Planned: sum of all activities scheduled for today
        let plannedTime = activities
            .filter { activity in
                calendar.startOfDay(for: activity.startTime) == today
            }
            .reduce(0) { $0 + $1.duration }
        
        // Actual: sum of all focus sessions for today
        let actualTime = focusSessions
            .filter { session in
                calendar.startOfDay(for: session.startDate) == today
            }
            .reduce(0) { $0 + $1.elapsed }
        
        let delta = actualTime - plannedTime
        
        return (planned: plannedTime, actual: actualTime, delta: delta)
    }
}
