import Foundation

public enum RecurrenceService {
    public static func activitiesForDate(_ date: Date, from activities: [Activity]) -> [Activity] {
        let calendar = Calendar.current
        let targetDay = calendar.startOfDay(for: date)

        return activities.compactMap { activity -> Activity? in
            let originalDay = calendar.startOfDay(for: activity.startTime)

            switch activity.recurrence {
            case .none:
                guard calendar.isDate(activity.startTime, inSameDayAs: date) else { return nil }
                return activity

            case .daily:
                guard targetDay >= originalDay else { return nil }
                return instanceOnDate(activity, targetDate: date, calendar: calendar)

            case .weekdays:
                guard targetDay >= originalDay else { return nil }
                let weekday = calendar.component(.weekday, from: date)
                guard (2...6).contains(weekday) else { return nil }
                return instanceOnDate(activity, targetDate: date, calendar: calendar)

            case .weekly:
                guard targetDay >= originalDay else { return nil }
                let originalWeekday = calendar.component(.weekday, from: activity.startTime)
                let targetWeekday = calendar.component(.weekday, from: date)
                guard originalWeekday == targetWeekday else { return nil }
                return instanceOnDate(activity, targetDate: date, calendar: calendar)

            case .monthly:
                guard targetDay >= originalDay else { return nil }
                let originalDayOfMonth = calendar.component(.day, from: activity.startTime)
                let targetDayOfMonth = calendar.component(.day, from: date)
                guard originalDayOfMonth == targetDayOfMonth else { return nil }
                return instanceOnDate(activity, targetDate: date, calendar: calendar)
            }
        }
        .sorted { $0.startTime < $1.startTime }
    }

    private static func instanceOnDate(_ template: Activity, targetDate: Date, calendar: Calendar) -> Activity {
        if calendar.isDate(template.startTime, inSameDayAs: targetDate) {
            return template
        }

        let timeComponents = calendar.dateComponents([.hour, .minute, .second], from: template.startTime)
        let dayStart = calendar.startOfDay(for: targetDate)
        let newStartTime = calendar.date(byAdding: timeComponents, to: dayStart) ?? dayStart

        let dateString = ISO8601DateFormatter().string(from: dayStart)
        let idInput = "\(template.id.uuidString)-\(dateString)"
        let deterministicID = UUID(deterministicFrom: idInput)

        var instance = template
        instance.id = deterministicID
        instance.startTime = newStartTime
        instance.isCompleted = false
        return instance
    }
}

extension UUID {
    init(deterministicFrom input: String) {
        let bytes = Array(input.utf8)
        var hash: [UInt8] = Array(repeating: 0, count: 16)
        for (i, byte) in bytes.enumerated() {
            hash[i % 16] ^= byte
        }
        // Set version 4 and variant bits for valid UUID format
        hash[6] = (hash[6] & 0x0F) | 0x40
        hash[8] = (hash[8] & 0x3F) | 0x80
        let uuid = NSUUID(uuidBytes: hash) as UUID
        self = uuid
    }
}
