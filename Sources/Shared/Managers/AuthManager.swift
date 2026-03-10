import Foundation
import Supabase

@MainActor
public class AuthManager: ObservableObject {
    @Published public var isAuthenticated = false
    @Published public var currentUserEmail: String?
    @Published public var errorMessage: String?

    private let supabaseService: SupabaseService?

    public init(supabaseService: SupabaseService?) {
        self.supabaseService = supabaseService
        Task {
            await checkAuth()
            await listenToAuthChanges()
        }
    }

    public func checkAuth() async {
        guard let service = supabaseService else {
            isAuthenticated = false
            return
        }
        if let user = await service.currentUser() {
            isAuthenticated = true
            currentUserEmail = user.email
        } else {
            isAuthenticated = false
            currentUserEmail = nil
        }
    }

    private func listenToAuthChanges() async {
        guard let service = supabaseService else { return }
        for await (event, session) in service.authStateChanges() {
            switch event {
            case .signedIn, .tokenRefreshed, .userUpdated:
                isAuthenticated = true
                currentUserEmail = session?.user.email
            case .signedOut:
                isAuthenticated = false
                currentUserEmail = nil
            default:
                break
            }
        }
    }

    public func signInWithEmail(email: String, password: String) async {
        guard let service = supabaseService else {
            errorMessage = "Supabase not configured"
            return
        }
        do {
            try await service.signIn(email: email, password: password)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func signUp(email: String, password: String) async {
        guard let service = supabaseService else {
            errorMessage = "Supabase not configured"
            return
        }
        do {
            try await service.signUp(email: email, password: password)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func signInWithApple(idToken: String, nonce: String) async {
        guard let service = supabaseService else {
            errorMessage = "Supabase not configured"
            return
        }
        do {
            try await service.signInWithApple(idToken: idToken, nonce: nonce)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    #if os(iOS)
    public func signInWithGoogle() async {
        guard let service = supabaseService else {
            errorMessage = "Supabase not configured"
            return
        }
        do {
            try await service.signInWithGoogle()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    #endif

    public func signOut() async {
        guard let service = supabaseService else { return }
        do {
            try await service.signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
