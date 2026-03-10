import Foundation

public protocol FocusSessionPersisting: AnyObject, Sendable {
    func loadFocusSessions() -> [FocusSession]
    func saveFocusSessions(_ sessions: [FocusSession])
}

@MainActor
public final class FocusTrackingEngine: ObservableObject {
    @Published public private(set) var sessions: [FocusSession] = []
    @Published public private(set) var currentSession: FocusSession?

    private let persistenceService: FocusSessionPersisting

    public init(persistenceService: FocusSessionPersisting) {
        self.persistenceService = persistenceService
        self.sessions = persistenceService.loadFocusSessions()
        // Recover any open session
        self.currentSession = sessions.first(where: { $0.isOpen })
    }

    public var isFocusing: Bool {
        currentSession != nil
    }

    public var currentFocusElapsed: TimeInterval {
        currentSession?.elapsed ?? 0
    }

    /// Total focus time for a given block across all sessions.
    public func totalFocusTime(for blockID: UUID) -> TimeInterval {
        FocusCalculator.totalFocusTime(for: blockID, sessions: sessions)
    }

    public func startFocus(blockID: UUID) {
        // Close any existing open session first
        if currentSession != nil {
            pauseFocus()
        }

        let session = FocusSession(blockID: blockID)
        sessions.append(session)
        currentSession = session
        persist()
    }

    public func pauseFocus() {
        guard let session = currentSession else { return }
        closeSession(session, at: Date())
    }

    /// Force-end focus at a specific time (used when block ends).
    public func forceEndFocus(at date: Date = Date()) {
        guard let session = currentSession else { return }
        closeSession(session, at: date)
    }

    /// Close orphaned sessions that are still open but whose block has ended.
    public func closeOrphanedSessions(activities: [Activity], at date: Date = Date()) {
        let orphans = FocusCalculator.orphanedSessions(sessions, activities: activities, at: date)
        for orphan in orphans {
            if let activity = activities.first(where: { $0.id == orphan.blockID }) {
                closeSession(orphan, at: activity.endTime)
            } else {
                closeSession(orphan, at: date)
            }
        }
    }

    private func closeSession(_ session: FocusSession, at date: Date) {
        guard let index = sessions.firstIndex(where: { $0.id == session.id }) else { return }
        sessions[index].endDate = date
        if currentSession?.id == session.id {
            currentSession = nil
        }
        persist()
    }

    private func persist() {
        persistenceService.saveFocusSessions(sessions)
    }
}
