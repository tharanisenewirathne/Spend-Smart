import SwiftUI
import LocalAuthentication

struct BiometricLockView: View {
    @Binding var isLocked: Bool
    @State private var isAuthenticating = false
    @State private var errorMessage: String?

    private var biometricIcon: String {
        switch BiometricService.shared.biometricType {
        case .faceID:   return "faceid"
        case .touchID:  return "touchid"
        case .opticID:  return "opticid"
        default:        return "lock.fill"
        }
    }

    private var biometricLabel: String {
        switch BiometricService.shared.biometricType {
        case .faceID:   return "Face ID"
        case .touchID:  return "Touch ID"
        case .opticID:  return "Optic ID"
        default:        return "Device Passcode"
        }
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            VStack(spacing: DesignSystem.Spacing.xl) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(DesignSystem.Colors.accent.opacity(0.15))
                        .frame(width: 120, height: 120)
                    Image(systemName: biometricIcon)
                        .font(.system(size: 52))
                        .foregroundStyle(DesignSystem.Colors.accent)
                }

                VStack(spacing: DesignSystem.Spacing.sm) {
                    Text("SpendSmart")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                    Text("Authenticate to continue")
                        .font(DesignSystem.Typography.body())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }

                if let error = errorMessage {
                    Text(error)
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.expense)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, DesignSystem.Spacing.xl)
                }

                Spacer()

                Button {
                    authenticate()
                } label: {
                    HStack(spacing: 10) {
                        if isAuthenticating {
                            ProgressView()
                                .tint(.white)
                                .scaleEffect(0.8)
                        } else {
                            Image(systemName: biometricIcon)
                                .font(.system(size: 18))
                        }
                        Text(isAuthenticating ? "Authenticating…" : "Unlock with \(biometricLabel)")
                            .font(DesignSystem.Typography.cardTitle())
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(DesignSystem.Colors.accent)
                    .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
                }
                .disabled(isAuthenticating)
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.bottom, DesignSystem.Spacing.xl)
            }
        }
        .task { authenticate() }
    }

    private func authenticate() {
        isAuthenticating = true
        errorMessage = nil
        Task {
            do {
                try await BiometricService.shared.authenticate(reason: "Unlock SpendSmart to access your finances.")
                isLocked = false
            } catch {
                errorMessage = (error as? AppError)?.errorDescription ?? error.localizedDescription
            }
            isAuthenticating = false
        }
    }
}

#Preview {
    BiometricLockView(isLocked: .constant(true))
}
