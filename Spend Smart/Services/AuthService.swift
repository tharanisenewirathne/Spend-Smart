import Foundation
import Security
import AuthenticationServices
import CryptoKit

final class AuthService: NSObject {
    static let shared = AuthService()

    private let keychainService = "com.tharani.Spend-Smart"
    private let sessionKey      = "userSession"
    private let userEmailKey    = "userEmail"
    private let userNameKey     = "userName"

    private override init() {}

    var isLoggedIn: Bool {
        loadFromKeychain(key: sessionKey) != nil
    }

    var currentUserEmail: String? {
        loadFromKeychain(key: userEmailKey)
    }

    var currentUserName: String? {
        loadFromKeychain(key: userNameKey)
    }

    static func isValidEmail(_ email: String) -> Bool {
        let pattern = #"^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$"#
        return email.range(of: pattern, options: .regularExpression) != nil
    }

    func register(fullName: String, email: String, password: String) throws {
        guard AuthService.isValidEmail(email) else {
            throw AppError.authFailure("Please enter a valid email address.")
        }
        guard password.count >= 8 else {
            throw AppError.authFailure("Password must be at least 8 characters.")
        }
        guard !fullName.trimmingCharacters(in: .whitespaces).isEmpty else {
            throw AppError.authFailure("Please enter your full name.")
        }
        let token = hashPassword(password) + "_" + email
        try saveToKeychain(key: sessionKey, value: token)
        try saveToKeychain(key: userEmailKey, value: email)
        try saveToKeychain(key: userNameKey, value: fullName)
    }

    func signIn(email: String, password: String) throws {
        guard !email.isEmpty, !password.isEmpty else {
            throw AppError.authFailure("Please enter your email and password.")
        }
        let expectedToken = hashPassword(password) + "_" + email
        guard let stored = loadFromKeychain(key: sessionKey), stored == expectedToken else {
            throw AppError.authFailure("Invalid email or password.")
        }
    }

    func signOut() {
        deleteFromKeychain(key: sessionKey)
    }

    func handleAppleSignIn(credential: ASAuthorizationAppleIDCredential) throws {
        let userId = credential.user
        let email  = credential.email ?? "apple_\(userId)@privaterelay.appleid.com"
        let name: String
        if let first = credential.fullName?.givenName, let last = credential.fullName?.familyName {
            name = "\(first) \(last)"
        } else {
            name = loadFromKeychain(key: userNameKey) ?? "Apple User"
        }
        let token = "apple_\(userId)"
        try saveToKeychain(key: sessionKey, value: token)
        try saveToKeychain(key: userEmailKey, value: email)
        try saveToKeychain(key: userNameKey, value: name)

        let settings = CoreDataStack.shared.fetchUserSettings()
        if settings.fullName == nil || settings.fullName!.isEmpty {
            settings.fullName = name
            settings.email = email
            CoreDataStack.shared.save()
        }
    }

    private func hashPassword(_ password: String) -> String {
        let data = Data(password.utf8)
        let hash = SHA256.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }

    private func saveToKeychain(key: String, value: String) throws {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key,
            kSecValueData as String:   data
        ]
        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw AppError.authFailure("Failed to save credentials (OSStatus \(status)).")
        }
    }

    private func loadFromKeychain(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key,
            kSecReturnData as String:  true,
            kSecMatchLimit as String:  kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func deleteFromKeychain(key: String) {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}
