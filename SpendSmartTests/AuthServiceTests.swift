import XCTest
@testable import Spend_Smart

final class AuthServiceTests: XCTestCase {

    private let service = AuthService.shared

    // Unique email per test run to avoid Keychain collisions across runs
    private var testEmail: String { "test_\(name.filter(\.isLetter))@example.com" }
    private let validPassword = "Password123"
    private let validName    = "Test User"

    override func tearDown() {
        super.tearDown()
        service.signOut()
    }

    // MARK: - Email validation

    func test_isValidEmail_valid() {
        XCTAssertTrue(AuthService.isValidEmail("user@example.com"))
        XCTAssertTrue(AuthService.isValidEmail("user+tag@sub.domain.io"))
        XCTAssertTrue(AuthService.isValidEmail("a@b.co"))
    }

    func test_isValidEmail_invalid() {
        XCTAssertFalse(AuthService.isValidEmail(""))
        XCTAssertFalse(AuthService.isValidEmail("@"))
        XCTAssertFalse(AuthService.isValidEmail("notanemail"))
        XCTAssertFalse(AuthService.isValidEmail("missing@tld"))
        XCTAssertFalse(AuthService.isValidEmail("@nodomain.com"))
        XCTAssertFalse(AuthService.isValidEmail("spaces in@email.com"))
    }

    // MARK: - Registration

    func test_register_withValidCredentials_succeeds() {
        XCTAssertNoThrow(try service.register(fullName: validName, email: testEmail, password: validPassword))
        XCTAssertTrue(service.isLoggedIn)
    }

    func test_register_withShortPassword_throws() {
        XCTAssertThrowsError(try service.register(fullName: validName, email: testEmail, password: "abc")) { err in
            let desc = (err as? AppError)?.errorDescription ?? ""
            XCTAssertTrue(desc.contains("8"), "Error should mention 8-character minimum")
        }
    }

    func test_register_withInvalidEmail_throws() {
        XCTAssertThrowsError(try service.register(fullName: validName, email: "bad", password: validPassword)) { err in
            let desc = (err as? AppError)?.errorDescription ?? ""
            XCTAssertTrue(desc.lowercased().contains("email"))
        }
    }

    func test_register_withEmptyName_throws() {
        XCTAssertThrowsError(try service.register(fullName: "   ", email: testEmail, password: validPassword)) { err in
            let desc = (err as? AppError)?.errorDescription ?? ""
            XCTAssertTrue(desc.lowercased().contains("name"))
        }
    }

    func test_register_withAtSignOnlyEmail_throws() {
        XCTAssertThrowsError(try service.register(fullName: validName, email: "@", password: validPassword))
    }

    // MARK: - Sign in

    func test_signIn_withCorrectCredentials_succeeds() throws {
        try service.register(fullName: validName, email: testEmail, password: validPassword)
        service.signOut()
        XCTAssertFalse(service.isLoggedIn)
        XCTAssertNoThrow(try service.signIn(email: testEmail, password: validPassword))
        XCTAssertTrue(service.isLoggedIn)
    }

    func test_signIn_withWrongPassword_throws() throws {
        try service.register(fullName: validName, email: testEmail, password: validPassword)
        service.signOut()
        XCTAssertThrowsError(try service.signIn(email: testEmail, password: "WrongPass99"))
    }

    func test_signIn_withEmptyCredentials_throws() {
        XCTAssertThrowsError(try service.signIn(email: "", password: ""))
    }

    func test_signIn_withEmptyEmail_throws() {
        XCTAssertThrowsError(try service.signIn(email: "", password: validPassword))
    }

    // MARK: - Sign out

    func test_signOut_clearsSession() throws {
        try service.register(fullName: validName, email: testEmail, password: validPassword)
        XCTAssertTrue(service.isLoggedIn)
        service.signOut()
        XCTAssertFalse(service.isLoggedIn)
    }

    func test_isLoggedIn_afterRegistration_isTrue() throws {
        try service.register(fullName: validName, email: testEmail, password: validPassword)
        XCTAssertTrue(service.isLoggedIn)
        XCTAssertEqual(service.currentUserEmail, testEmail)
    }

    func test_currentUserName_storedCorrectly() throws {
        try service.register(fullName: validName, email: testEmail, password: validPassword)
        XCTAssertEqual(service.currentUserName, validName)
    }
}
