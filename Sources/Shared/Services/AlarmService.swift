#if os(iOS)
import UIKit
#elseif os(watchOS)
import WatchKit
#endif
import Foundation
import UserNotifications

public final class AlarmService: ObservableObject, @unchecked Sendable {
    public static let shared = AlarmService()

    @Published public var isAlarmActive: Bool = false

    private var hapticTimer: Timer?

    private init() {}

    public func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    /// Schedules a local notification to fire when `activity` ends.
    public func scheduleBlockEndNotification(for activity: Activity, nextTitle: String?) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["block-end"])

        let content = UNMutableNotificationContent()
        content.title = "Block ended: \(activity.title)"
        content.body = nextTitle.map { "Time to start: \($0)" } ?? "Your scheduled block has ended."
        content.sound = .defaultCritical
        content.interruptionLevel = .timeSensitive

        let fireDate = activity.endTime
        guard fireDate > Date() else { return }

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: "block-end", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    public func cancelBlockEndNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["block-end"])
    }

    /// Start repeating haptic feedback every 2 seconds.
    @MainActor
    public func scheduleRepeatingHaptic() {
        stopRepeatingHaptic()
        isAlarmActive = true
        triggerHaptic()
        hapticTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.triggerHaptic()
            }
        }
    }

    /// Stop repeating haptic feedback.
    @MainActor
    public func stopRepeatingHaptic() {
        hapticTimer?.invalidate()
        hapticTimer = nil
        isAlarmActive = false
    }

    /// Acknowledge the alarm — stops haptic and clears state.
    @MainActor
    public func acknowledgeAlarm() {
        stopRepeatingHaptic()
    }

    @MainActor
    private func triggerHaptic() {
        #if os(iOS)
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        #elseif os(watchOS)
        WKInterfaceDevice.current().play(.notification)
        #endif
    }
}
