import Foundation

@Observable
final class AuthService {
    var isSignedIn: Bool = false
    var currentUser: User? = nil

    private let nameKey = "user_display_name"
    private let userIdKey = "user_local_id"

    init() {
        restoreSession()
    }

    func signIn(displayName: String) {
        let name = displayName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }

        let userId = UserDefaults.standard.string(forKey: userIdKey) ?? UUID().uuidString
        UserDefaults.standard.set(userId, forKey: userIdKey)
        UserDefaults.standard.set(name, forKey: nameKey)

        currentUser = User(id: userId, displayName: name, openStatus: .closed)
        isSignedIn = true
    }

    func signOut() {
        UserDefaults.standard.removeObject(forKey: nameKey)
        currentUser = nil
        isSignedIn = false
    }

    func updateDisplayName(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, var user = currentUser else { return }
        UserDefaults.standard.set(trimmed, forKey: nameKey)
        user.displayName = trimmed
        currentUser = user
    }

    private func restoreSession() {
        guard let name = UserDefaults.standard.string(forKey: nameKey),
              let userId = UserDefaults.standard.string(forKey: userIdKey) else { return }
        currentUser = User(id: userId, displayName: name, openStatus: .closed)
        isSignedIn = true
    }
}
