import Foundation

enum UserSession {
    private static let idKey = "user_session_id"

    static var id: String {
        if let existing = UserDefaults.standard.string(forKey: idKey) {
            return existing
        }
        let created = UUID().uuidString
        UserDefaults.standard.set(created, forKey: idKey)
        return created
    }

    static var displayName: String {
        "Гость \(id.prefix(4))"
    }
}
