import SwiftUI

struct ForgotPasswordView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var isAuthenticated: Bool

    @State private var email = ""
    @State private var submitted = false
    @State private var showReset = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            VStack(spacing: DesignSystem.Spacing.lg) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                    }
                    Spacer()
                }
                .padding(.top, 20)

                if submitted {
                    resetSentView
                } else {
                    enterEmailView
                }

                Spacer()
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
        }
        .sheet(isPresented: $showReset) {
            ResetPasswordView(isAuthenticated: $isAuthenticated, email: email)
        }
        .alert(
            "Error",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )
        ) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var enterEmailView: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            Image(systemName: "lock.rotation")
                .font(.system(size: 56))
                .foregroundStyle(DesignSystem.Colors.accent)

            VStack(spacing: 6) {
                Text("Forgot Password?")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Text("Enter your email and we'll send you a reset link.")
                    .font(DesignSystem.Typography.body())
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            SSTextField(placeholder: "Email address", text: $email, keyboardType: .emailAddress)

            SSButton("Send Reset Link") { sendReset() }
        }
    }

    private var resetSentView: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(DesignSystem.Colors.accent)

            VStack(spacing: 6) {
                Text("Email Sent!")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Text("Check \(email) for further instructions.")
                    .font(DesignSystem.Typography.body())
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            SSButton("Reset Password") { showReset = true }
            SSButton("Resend Email") { sendReset() }
            SSButton("Back to Sign In", color: DesignSystem.Colors.surface) { dismiss() }
        }
    }

    private func sendReset() {
        guard !email.isEmpty, email.contains("@") else {
            errorMessage = "Please enter a valid email address."; return
        }
        submitted = true
    }
}

#Preview {
    ForgotPasswordView(isAuthenticated: .constant(false))
}
