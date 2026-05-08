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
    private let userPasswordPrefix = "userPassword_"
    private let userNamePrefix     = "storedUserName_"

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
        let normalizedEmail = email.lowercased()
        guard AuthService.isValidEmail(normalizedEmail) else {
            throw AppError.authFailure("Please enter a valid email address.")
        }
        guard password.count >= 8 else {
            throw AppError.authFailure("Password must be at least 8 characters.")
        }
        guard !fullName.trimmingCharacters(in: .whitespaces).isEmpty else {
            throw AppError.authFailure("Please enter your full name.")
        }
        if loadFromKeychain(key: userPasswordKey(for: normalizedEmail)) != nil {
            throw AppError.authFailure("An account with this email already exists.")
        }
        let passwordHash = hashPassword(password)
        try saveToKeychain(key: userPasswordKey(for: normalizedEmail), value: passwordHash)
        try saveToKeychain(key: storedUserNameKey(for: normalizedEmail), value: fullName)

        let token = passwordHash + "_" + normalizedEmail
        try saveToKeychain(key: sessionKey, value: token)
        try saveToKeychain(key: userEmailKey, value: normalizedEmail)
        try saveToKeychain(key: userNameKey, value: fullName)

        let settings = CoreDataStack.shared.fetchUserSettings()
        if settings.fullName == nil || settings.fullName!.isEmpty {
            settings.fullName = fullName
            settings.email = normalizedEmail
            CoreDataStack.shared.save()
        }
    }

    func signIn(email: String, password: String) throws {
        let normalizedEmail = email.lowercased()
        guard !normalizedEmail.isEmpty, !password.isEmpty else {
            throw AppError.authFailure("Please enter your email and password.")
        }
        guard let storedHash = loadFromKeychain(key: userPasswordKey(for: normalizedEmail)) else {
            throw AppError.authFailure("Invalid email or password.")
        }
        let expectedToken = hashPassword(password) + "_" + normalizedEmail
        let storedToken = storedHash + "_" + normalizedEmail
        guard expectedToken == storedToken else {
            throw AppError.authFailure("Invalid email or password.")
        }
        try saveToKeychain(key: sessionKey, value: storedToken)
        try saveToKeychain(key: userEmailKey, value: normalizedEmail)
        if let storedName = loadFromKeychain(key: storedUserNameKey(for: normalizedEmail)) {
            try saveToKeychain(key: userNameKey, value: storedName)
        }
    }

    func resetPassword(email: String, newPassword: String) throws {
        let normalizedEmail = email.lowercased()
        guard AuthService.isValidEmail(normalizedEmail) else {
            throw AppError.authFailure("Please enter a valid email address.")
        }
        guard newPassword.count >= 8 else {
            throw AppError.authFailure("Password must be at least 8 characters.")
        }
        guard loadFromKeychain(key: userPasswordKey(for: normalizedEmail)) != nil else {
            throw AppError.authFailure("No account found with this email address.")
        }
        let newPasswordHash = hashPassword(newPassword)
        try saveToKeychain(key: userPasswordKey(for: normalizedEmail), value: newPasswordHash)
    }

    func signOut() {
        deleteFromKeychain(key: sessionKey)
        deleteFromKeychain(key: userEmailKey)
        deleteFromKeychain(key: userNameKey)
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

    private func userPasswordKey(for email: String) -> String {
        userPasswordPrefix + email
    }

    private func storedUserNameKey(for email: String) -> String {
        userNamePrefix + email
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
