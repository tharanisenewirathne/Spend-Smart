import SwiftUI
import AuthenticationServices

struct RegisterView: View {
    @Binding var isAuthenticated: Bool
    @Binding var showRegister: Bool

    @State private var fullName  = ""
    @State private var email     = ""
    @State private var password  = ""
    @State private var confirm   = ""
    @State private var showPw    = false
    @State private var showCf    = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: DesignSystem.Spacing.lg) {
                    Spacer().frame(height: 60)

                    VStack(spacing: 6) {
                        Text("Create Account")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                        Text("Start tracking your expenses today")
                            .font(DesignSystem.Typography.body())
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                    }

                    VStack(spacing: DesignSystem.Spacing.md) {
                        SSTextField(placeholder: "Full name", text: $fullName)
                        SSTextField(placeholder: "Email address", text: $email, keyboardType: .emailAddress)
                        passwordField(label: "Password", text: $password, show: $showPw)
                        passwordField(label: "Confirm password", text: $confirm, show: $showCf)
                    }

                    SSButton("Create Account") { register() }

                    orDivider

                    SignInWithAppleButton(.signUp) { req in
                        req.requestedScopes = [.fullName, .email]
                    } onCompletion: { result in
                        handleApple(result: result)
                    }
                    .signInWithAppleButtonStyle(.black)
                    .frame(height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))

                    HStack(spacing: 4) {
                        Text("Already have an account?")
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                        Button("Sign In") { showRegister = false }
                            .foregroundStyle(DesignSystem.Colors.accent)
                            .fontWeight(.semibold)
                    }
                    .font(DesignSystem.Typography.body())

                    Spacer().frame(height: 40)
                }
                .padding(.horizontal, DesignSystem.Spacing.lg)
            }
        }
        .alert(
            "Registration Failed",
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

    private func passwordField(label: String, text: Binding<String>, show: Binding<Bool>) -> some View {
        HStack {
            if show.wrappedValue {
                TextField(label, text: text)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
            } else {
                SecureField(label, text: text)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
            }
            Button { show.wrappedValue.toggle() } label: {
                Image(systemName: show.wrappedValue ? "eye.slash" : "eye")
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, 14)
        .background(DesignSystem.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
    }

    private var orDivider: some View {
        HStack {
            Rectangle().fill(DesignSystem.Colors.divider).frame(height: 1)
            Text("or")
                .font(DesignSystem.Typography.caption())
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .padding(.horizontal, 8)
            Rectangle().fill(DesignSystem.Colors.divider).frame(height: 1)
        }
    }

    private func register() {
        guard password == confirm else {
            errorMessage = "Passwords do not match."; return
        }
        do {
            try AuthService.shared.register(fullName: fullName, email: email.lowercased(), password: password)
            isAuthenticated = true
        } catch let err as AppError {
            errorMessage = err.errorDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func handleApple(result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let auth):
            if let cred = auth.credential as? ASAuthorizationAppleIDCredential {
                do {
                    try AuthService.shared.handleAppleSignIn(credential: cred)
                    isAuthenticated = true
                } catch { errorMessage = error.localizedDescription }
            }
        case .failure(let error):
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    RegisterView(isAuthenticated: .constant(false), showRegister: .constant(true))
}
