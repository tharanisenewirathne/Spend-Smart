import SwiftUI

struct ResetPasswordView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var isAuthenticated: Bool

    let email: String

    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var showPassword = false
    @State private var showConfirmPassword = false
    @State private var errorMessage: String?
    @State private var isLoading = false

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

                VStack(spacing: DesignSystem.Spacing.lg) {
                    Image(systemName: "lock.open.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(DesignSystem.Colors.accent)

                    VStack(spacing: 6) {
                        Text("Reset Password")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                        Text("Create a new password for your account")
                            .font(DesignSystem.Typography.body())
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                    }

                    VStack(spacing: DesignSystem.Spacing.md) {
                        HStack {
                            if showPassword {
                                TextField("New Password", text: $newPassword)
                                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                            } else {
                                SecureField("New Password", text: $newPassword)
                                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                            }
                            Button {
                                showPassword.toggle()
                            } label: {
                                Image(systemName: showPassword ? "eye.slash" : "eye")
                                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                            }
                        }
                        .padding(.horizontal, DesignSystem.Spacing.md)
                        .padding(.vertical, 14)
                        .background(DesignSystem.Colors.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))

                        HStack {
                            if showConfirmPassword {
                                TextField("Confirm Password", text: $confirmPassword)
                                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                            } else {
                                SecureField("Confirm Password", text: $confirmPassword)
                                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                            }
                            Button {
                                showConfirmPassword.toggle()
                            } label: {
                                Image(systemName: showConfirmPassword ? "eye.slash" : "eye")
                                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                            }
                        }
                        .padding(.horizontal, DesignSystem.Spacing.md)
                        .padding(.vertical, 14)
                        .background(DesignSystem.Colors.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
                    }

                    SSButton("Reset Password") {
                        resetPassword()
                    }
                    .disabled(isLoading)
                }

                Spacer()
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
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

    private func resetPassword() {
        guard !newPassword.isEmpty else {
            errorMessage = "Please enter a new password."
            return
        }
        guard newPassword == confirmPassword else {
            errorMessage = "Passwords do not match."
            return
        }

        isLoading = true
        do {
            try AuthService.shared.resetPassword(email: email, newPassword: newPassword)
            try AuthService.shared.signIn(email: email, password: newPassword)
            isAuthenticated = true
            dismiss()
        } catch let err as AppError {
            errorMessage = err.errorDescription
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

#Preview {
    ResetPasswordView(isAuthenticated: .constant(false), email: "user@example.com")
}
