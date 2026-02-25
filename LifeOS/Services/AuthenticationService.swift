import Foundation
import LocalAuthentication

@Observable
final class AuthenticationService {

    private(set) var isAuthenticated = false
    private(set) var authenticationError: String?

    func authenticate() async {
        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            // Fall back to passcode if biometrics unavailable
            await authenticateWithPasscode()
            return
        }

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "Unlock LifeOS"
            )
            await MainActor.run {
                isAuthenticated = success
            }
        } catch {
            await authenticateWithPasscode()
        }
    }

    private func authenticateWithPasscode() async {
        let context = LAContext()

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "Unlock LifeOS"
            )
            await MainActor.run {
                isAuthenticated = success
            }
        } catch let error {
            await MainActor.run {
                authenticationError = error.localizedDescription
                isAuthenticated = false
            }
        }
    }

    func lock() {
        isAuthenticated = false
        authenticationError = nil
    }
}
