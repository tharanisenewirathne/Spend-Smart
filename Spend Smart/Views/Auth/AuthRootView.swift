import SwiftUI

struct AuthRootView: View {
    @Binding var isAuthenticated: Bool
    @State private var showRegister = false

    var body: some View {
        if showRegister {
            RegisterView(isAuthenticated: $isAuthenticated, showRegister: $showRegister)
        } else {
            LoginView(isAuthenticated: $isAuthenticated, showRegister: $showRegister)
        }
    }
}
