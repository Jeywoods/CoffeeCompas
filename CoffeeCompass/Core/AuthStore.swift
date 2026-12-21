import Foundation
import Observation
import Supabase

struct AuthAccount: Equatable {
    let id: UUID
    let email: String?
}

enum AuthState: Equatable {
    case loading
    case signedOut
    case signedIn(AuthAccount)
}

@Observable
@MainActor
final class AuthStore {
    private(set) var state: AuthState
    private(set) var isBusy = false
    var errorMessage: String?

    init() {
        if SupabaseConfig.isConfigured {
            state = .loading
        } else {
            state = .signedIn(AuthAccount(id: UUID(), email: nil))
        }
    }

    var isMockMode: Bool {
        !SupabaseConfig.isConfigured
    }

    var account: AuthAccount? {
        if case .signedIn(let account) = state {
            return account
        }
        return nil
    }

    func clearError() {
        errorMessage = nil
    }

    func restore() async {
        guard SupabaseConfig.isConfigured else { return }
        state = .loading
        do {
            let session = try await SupabaseConfig.client.auth.session
            state = .signedIn(AuthAccount(id: session.user.id, email: session.user.email))
        } catch {
            state = .signedOut
        }
    }

    func signIn(email: String, password: String) async {
        guard !isBusy else { return }
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }
        do {
            let session = try await SupabaseConfig.client.auth.signIn(
                email: email.trimmed,
                password: password
            )
            state = .signedIn(AuthAccount(id: session.user.id, email: session.user.email))
        } catch {
            errorMessage = Self.message(for: error)
        }
    }

    func signUp(email: String, password: String) async {
        guard !isBusy else { return }
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }
        do {
            let response = try await SupabaseConfig.client.auth.signUp(
                email: email.trimmed,
                password: password
            )
            if let session = response.session {
                state = .signedIn(AuthAccount(id: session.user.id, email: session.user.email))
            } else {
                errorMessage = "Аккаунт создан, но Supabase требует подтвердить email. Выключи Confirm email в Dashboard и попробуй войти."
            }
        } catch {
            errorMessage = Self.message(for: error)
        }
    }

    func continueAsGuest() async {
        guard !isBusy else { return }
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }
        do {
            let session = try await SupabaseConfig.client.auth.signInAnonymously()
            state = .signedIn(AuthAccount(id: session.user.id, email: nil))
        } catch {
            errorMessage = Self.message(for: error)
        }
    }

    func signOut() async {
        guard SupabaseConfig.isConfigured else { return }
        guard !isBusy else { return }
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }
        do {
            try await SupabaseConfig.client.auth.signOut(scope: .local)
        } catch {
            errorMessage = Self.message(for: error)
        }
        state = .signedOut
    }

    private static func message(for error: Error) -> String {
        let text = error.localizedDescription
        let lower = text.lowercased()
        if lower.contains("invalid login credentials") {
            return "Неверный email или пароль"
        }
        if lower.contains("already registered") || lower.contains("already exists") {
            return "Пользователь с таким email уже зарегистрирован"
        }
        if lower.contains("password") && (lower.contains("characters") || lower.contains("6")) {
            return "Пароль должен быть не короче 6 символов"
        }
        if lower.contains("email") && lower.contains("invalid") {
            return "Некорректный email"
        }
        if lower.contains("network") || lower.contains("offline") || lower.contains("internet") {
            return "Нет соединения с интернетом"
        }
        return text
    }
}
