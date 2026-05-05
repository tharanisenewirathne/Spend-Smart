import SwiftUI

struct SecuritySettingsView: View {
    @State private var vm = SettingsViewModel()

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            List {
                Section(header:
                    Text("BIOMETRIC LOCK")
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .textCase(nil)
                ) {
                    Toggle(isOn: $vm.biometricEnabled) {
                        HStack(spacing: DesignSystem.Spacing.sm) {
                            Image(systemName: "faceid")
                                .foregroundStyle(DesignSystem.Colors.accent)
                                .frame(width: 24)
                            Text("Face ID / Touch ID Lock")
                                .font(DesignSystem.Typography.body())
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                        }
                    }
                    .tint(DesignSystem.Colors.accent)
                    .onChange(of: vm.biometricEnabled) { _, _ in vm.save() }
                    .listRowBackground(DesignSystem.Colors.surface)

                    Toggle(isOn: $vm.lockOnBackground) {
                        HStack(spacing: DesignSystem.Spacing.sm) {
                            Image(systemName: "lock.rotation")
                                .foregroundStyle(DesignSystem.Colors.accent)
                                .frame(width: 24)
                            Text("Lock When App Backgrounds")
                                .font(DesignSystem.Typography.body())
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                        }
                    }
                    .tint(DesignSystem.Colors.accent)
                    .onChange(of: vm.lockOnBackground) { _, _ in vm.save() }
                    .listRowBackground(DesignSystem.Colors.surface)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Security")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(DesignSystem.Colors.background, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear { vm.load() }
    }
}
