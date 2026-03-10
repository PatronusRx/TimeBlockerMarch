import Foundation
import Supabase

public struct SupabaseConfiguration: Sendable {
    public let url: URL
    public let anonKey: String

    public init(url: URL, anonKey: String) {
        self.url = url
        self.anonKey = anonKey
    }

    public static func fromEnvironment() throws -> SupabaseConfiguration {
        let environment = ProcessInfo.processInfo.environment
        guard
            let rawURL = environment["SUPABASE_URL"],
            let url = URL(string: rawURL),
            let anonKey = environment["SUPABASE_ANON_KEY"],
            !anonKey.isEmpty
        else {
            throw SupabaseServiceError.missingConfiguration
        }

        return SupabaseConfiguration(url: url, anonKey: anonKey)
    }
}

public enum SupabaseServiceError: LocalizedError {
    case missingConfiguration
    case missingUser
    case invalidResponse

    public var errorDescription: String? {
        switch self {
        case .missingConfiguration:
            return "Supabase configuration is missing."
        case .missingUser:
            return "The authenticated user could not be resolved."
        case .invalidResponse:
            return "The Supabase response could not be decoded."
        }
    }
}

public final class SupabaseService: @unchecked Sendable {
    private let client: SupabaseClient

    public init(configuration: SupabaseConfiguration) {
        self.client = SupabaseClient(
            supabaseURL: configuration.url,
            supabaseKey: configuration.anonKey
        )
    }

    public convenience init() throws {
        try self.init(configuration: .fromEnvironment())
    }

    public func signIn(email: String, password: String) async throws {
        try await client.auth.signIn(email: email, password: password)
    }

    public func signUp(email: String, password: String) async throws {
        _ = try await client.auth.signUp(email: email, password: password)
    }

    public func signInWithApple(idToken: String, nonce: String) async throws {
        try await client.auth.signInWithIdToken(
            credentials: .init(provider: .apple, idToken: idToken, nonce: nonce)
        )
    }

    #if os(iOS)
    public func signInWithGoogle() async throws {
        try await client.auth.signInWithOAuth(
            provider: .google,
            redirectTo: URL(string: "com.timeblock.ios://auth-callback")
        )
    }
    #endif

    public func signOut() async throws {
        try await client.auth.signOut()
    }

    public func currentUser() async -> User? {
        client.auth.currentUser
    }

    public func authStateChanges() -> AsyncStream<(event: AuthChangeEvent, session: Session?)> {
        client.auth.authStateChanges
    }

    public func uploadActivities(_ activities: [Activity]) async throws {
        guard let userID = await currentUser()?.id else {
            throw SupabaseServiceError.missingUser
        }

        let payload = activities.map { ActivityRecord(activity: $0, fallbackUserID: userID) }
        try await client
            .from("activities")
            .upsert(payload)
            .execute()
    }

    public func fetchActivities() async throws -> [Activity] {
        let userID = await currentUser()?.id
        guard let userID else {
            return []
        }

        let rows: [ActivityRecord] = try await client
            .from("activities")
            .select()
            .eq("user_id", value: userID.uuidString)
            .order("start_time", ascending: true)
            .execute()
            .value

        return rows.map(\.activity)
    }
}

private struct ActivityRecord: Codable, Sendable {
    let id: UUID
    let user_id: UUID?
    let title: String
    let category: String
    let start_time: Date
    let duration: Double
    let is_completed: Bool
    let updated_at: Date
    let recurrence: String

    init(activity: Activity, fallbackUserID: UUID? = nil) {
        self.id = activity.id
        self.user_id = activity.userId ?? fallbackUserID
        self.title = activity.title
        self.category = activity.category.rawValue
        self.start_time = activity.startTime
        self.duration = activity.duration
        self.is_completed = activity.isCompleted
        self.updated_at = activity.updatedAt
        self.recurrence = activity.recurrence.rawValue
    }

    var activity: Activity {
        Activity(
            id: id,
            userId: user_id,
            title: title,
            category: Activity.Category(rawValue: category) ?? .other,
            startTime: start_time,
            duration: duration,
            isCompleted: is_completed,
            updatedAt: updated_at,
            recurrence: Activity.Recurrence(rawValue: recurrence) ?? .none
        )
    }
}
