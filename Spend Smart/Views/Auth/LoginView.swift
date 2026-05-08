import SwiftUI
import AuthenticationServices

struct LoginView: View {
    @Binding var isAuthenticated: Bool
    @Binding var showRegister: Bool

    @State private var email    = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var showForgot = false
    @State private var errorMessage: String?
    @State private var isLoading = false

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: DesignSystem.Spacing.lg) {
                    Spacer().frame(height: 60)

                    appIcon
                    headerText
                    formFields
                    signInButton
                    orDivider
                    socialButtons
                    signUpLink

                    Spacer().frame(height: 40)
                }
                .padding(.horizontal, DesignSystem.Spacing.lg)
            }
        }
        .sheet(isPresented: $showForgot) {
            ForgotPasswordView(isAuthenticated: $isAuthenticated)
        }
        .alert(
            "Sign In Failed",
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

    private var appIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(DesignSystem.Colors.accent)
                .frame(width: 72, height: 72)
            Image(systemName: "wallet.bifold.fill")
                .font(.system(size: 32))
                .foregroundStyle(.white)
        }
    }

    private var headerText: some View {
        VStack(spacing: 6) {
            Text("Welcome Back")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(DesignSystem.Colors.textPrimary)
            Text("Sign in to continue")
                .font(DesignSystem.Typography.body())
                .foregroundStyle(DesignSystem.Colors.textSecondary)
        }
    }

    private var formFields: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            SSTextField(placeholder: "Email address", text: $email, keyboardType: .emailAddress)

            HStack {
                if showPassword {
                    TextField("Password", text: $password)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                } else {
                    SecureField("Password", text: $password)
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
                Spacer()
                Button("Forgot Password?") { showForgot = true }
                    .font(DesignSystem.Typography.body())
                    .foregroundStyle(DesignSystem.Colors.accent)
            }
        }
    }

    private var signInButton: some View {
        SSButton("Sign In") {
            signIn()
        }
    }

    private var orDivider: some View {
        HStack {
            Rectangle().fill(DesignSystem.Colors.divider).frame(height: 1)
            Text("or continue with")
                .font(DesignSystem.Typography.caption())
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .padding(.horizontal, 8)
            Rectangle().fill(DesignSystem.Colors.divider).frame(height: 1)
        }
    }

    private var socialButtons: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            SignInWithAppleButton(.signIn) { request in
                request.requestedScopes = [.fullName, .email]
            } onCompletion: { result in
                handleAppleSignIn(result: result)
            }
            .signInWithAppleButtonStyle(.black)
            .frame(height: 52)
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))

            Button {
                signInWithGoogle()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "g.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.blue)
                    Text("Sign in with Google")
                        .font(DesignSystem.Typography.cardTitle())
                        .foregroundStyle(.black)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
            }
        }
    }

    private var signUpLink: some View {
        HStack(spacing: 4) {
            Text("Don't have an account?")
                .foregroundStyle(DesignSystem.Colors.textSecondary)
            Button("Sign Up") { showRegister = true }
                .foregroundStyle(DesignSystem.Colors.accent)
                .fontWeight(.semibold)
        }
        .font(DesignSystem.Typography.body())
    }

    private func signIn() {
        isLoading = true
        do {
            try AuthService.shared.signIn(email: email.lowercased(), password: password)
            isAuthenticated = true
        } catch let err as AppError {
            errorMessage = err.errorDescription
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func handleAppleSignIn(result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let auth):
            if let credential = auth.credential as? ASAuthorizationAppleIDCredential {
                do {
                    try AuthService.shared.handleAppleSignIn(credential: credential)
                    isAuthenticated = true
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        case .failure(let error):
            errorMessage = error.localizedDescription
        }
    }

    private func signInWithGoogle() {
        errorMessage = "Google Sign In requires GoogleService-Info.plist. Add the GoogleSignIn SDK via Swift Package Manager."
    }
}

#Preview {
    LoginView(isAuthenticated: .constant(false), showRegister: .constant(false))
}
