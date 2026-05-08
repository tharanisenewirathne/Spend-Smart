import SwiftUI

@main
struct SpendSmartApp: App {
    @Environment(\.scenePhase) private var scenePhase
    private let stack = CoreDataStack.shared
    @State private var isLocked = true
    @State private var isAuthenticated = false
    @State private var hasCompletedOnboarding = false

    init() {
        stack.seedDefaultCategories()
        let settings = stack.fetchUserSettings()
        _isAuthenticated = State(initialValue: AuthService.shared.isLoggedIn)
        _isLocked = State(initialValue: settings.biometricLockEnabled && AuthService.shared.isLoggedIn)
        _hasCompletedOnboarding = State(initialValue: settings.hasCompletedOnboarding)
    }

    var body: some Scene {
        WindowGroup {
            rootView
                .environment(\.managedObjectContext, stack.viewContext)
                .preferredColorScheme(.dark)
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        stack.processPendingSiriTransactions()
                    } else if phase == .background {
                        let settings = stack.fetchUserSettings()
                        if settings.biometricLockEnabled && settings.lockOnBackground {
                            isLocked = true
                        }
                    }
                }
        }
    }

    @ViewBuilder
    private var rootView: some View {
        if !isAuthenticated {
            AuthRootView(isAuthenticated: $isAuthenticated)
        } else if !hasCompletedOnboarding {
            OnboardingFlowView(hasCompletedOnboarding: $hasCompletedOnboarding)
        } else if isLocked {
            BiometricLockView(isLocked: $isLocked)
        } else {
            MainTabView()
        }
    }
}
