import Foundation

public protocol ActivityPersisting: AnyObject, Sendable {
    func loadActivities() -> [Activity]
    func saveActivities(_ activities: [Activity], lastModified: Date)
    func lastModified() -> Date?
}

public protocol SettingsPersisting: AnyObject, Sendable {
    func loadSettings() -> AppSettings
    func saveSettings(_ settings: AppSettings)
}

public final class SharedPersistenceService: ActivityPersisting, FocusSessionPersisting, SettingsPersisting, @unchecked Sendable {
    private let userDefaults: UserDefaults
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSLock()

    public init(userDefaults: UserDefaults = SharedDefaultsService.userDefaults) {
        self.userDefaults = userDefaults
        self.encoder = JSONEncoder()
        self.decoder = JSONDecoder()
    }

    public func loadActivities() -> [Activity] {
        lock.lock()
        defer { lock.unlock() }

        guard let data = userDefaults.data(forKey: SharedDefaultsService.activitiesKey) else {
            return []
        }

        do {
            return try decoder.decode([Activity].self, from: data)
        } catch {
            return []
        }
    }

    public func saveActivities(_ activities: [Activity], lastModified: Date = Date()) {
        lock.lock()
        defer { lock.unlock() }

        do {
            let data = try encoder.encode(activities)
            userDefaults.set(data, forKey: SharedDefaultsService.activitiesKey)
            userDefaults.set(lastModified, forKey: SharedDefaultsService.lastModifiedKey)
            userDefaults.synchronize()
        } catch {
            assertionFailure("Failed to persist activities: \(error)")
        }
    }

    public func lastModified() -> Date? {
        lock.lock()
        defer { lock.unlock() }
        return userDefaults.object(forKey: SharedDefaultsService.lastModifiedKey) as? Date
    }

    // MARK: - FocusSessionPersisting

    public func loadFocusSessions() -> [FocusSession] {
        lock.lock()
        defer { lock.unlock() }

        guard let data = userDefaults.data(forKey: SharedDefaultsService.focusSessionsKey) else {
            return []
        }

        do {
            return try decoder.decode([FocusSession].self, from: data)
        } catch {
            return []
        }
    }

    public func saveFocusSessions(_ sessions: [FocusSession]) {
        lock.lock()
        defer { lock.unlock() }

        do {
            let data = try encoder.encode(sessions)
            userDefaults.set(data, forKey: SharedDefaultsService.focusSessionsKey)
            userDefaults.synchronize()
        } catch {
            assertionFailure("Failed to persist focus sessions: \(error)")
        }
    }

    // MARK: - SettingsPersisting

    public func loadSettings() -> AppSettings {
        lock.lock()
        defer { lock.unlock() }

        guard let data = userDefaults.data(forKey: SharedDefaultsService.appSettingsKey) else {
            return AppSettings()
        }

        do {
            return try decoder.decode(AppSettings.self, from: data)
        } catch {
            return AppSettings()
        }
    }

    public func saveSettings(_ settings: AppSettings) {
        lock.lock()
        defer { lock.unlock() }

        do {
            let data = try encoder.encode(settings)
            userDefaults.set(data, forKey: SharedDefaultsService.appSettingsKey)
            userDefaults.synchronize()
        } catch {
            assertionFailure("Failed to persist settings: \(error)")
        }
    }
}
