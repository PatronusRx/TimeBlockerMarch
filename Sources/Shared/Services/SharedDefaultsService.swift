import Foundation

public enum SharedDefaultsService {
    public static let appGroupIdentifier = "group.com.timeblock.app"
    public static let activitiesKey = "activities"
    public static let lastModifiedKey = "activities_last_modified"
    public static let focusSessionsKey = "focus_sessions"
    public static let appSettingsKey = "app_settings"

    public static var userDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }
}
