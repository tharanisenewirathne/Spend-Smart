import LocalAuthentication
import Foundation

final class BiometricService {
    static let shared = BiometricService()
    private init() {}

    var biometricType: LABiometryType {
        let ctx = LAContext()
        _ = ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        return ctx.biometryType
    }

    var isAvailable: Bool {
        let ctx = LAContext()
        return ctx.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    }

    func authenticate(reason: String) async throws {
        let ctx = LAContext()
        var error: NSError?
        let policy: LAPolicy = ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
            ? .deviceOwnerAuthenticationWithBiometrics
            : .deviceOwnerAuthentication

        guard ctx.canEvaluatePolicy(policy, error: &error) else {
            throw AppError.biometricUnavailable
        }

        do {
            let result = try await ctx.evaluatePolicy(policy, localizedReason: reason)
            if !result { throw AppError.biometricFailed(NSError(domain: "BiometricService", code: -1)) }
        } catch {
            throw AppError.biometricFailed(error)
        }
    }
}
