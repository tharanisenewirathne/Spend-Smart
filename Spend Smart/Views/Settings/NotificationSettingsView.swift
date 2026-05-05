import SwiftUI

struct NotificationSettingsView: View {
    @State private var vm = SettingsViewModel()

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            List {
                Section(header:
                    Text("NOTIFICATION PREFERENCES")
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                        .textCase(nil)
                ) {
                    toggle("Budget Alert (80%)", icon: "bell.badge.fill", binding: $vm.notifyBudgetAlert)
                    toggle("Overspend Alert", icon: "exclamationmark.triangle.fill", binding: $vm.notifyOverspend)
                    toggle("Weekly Summary", icon: "calendar.badge.clock", binding: $vm.notifyWeeklySummary)
                    toggle("Bill Reminders", icon: "doc.text.fill", binding: $vm.notifyBillReminder)
                    toggle("Monthly Report", icon: "chart.bar.doc.horizontal.fill", binding: $vm.notifyMonthlyReport)
                }
                .listRowBackground(DesignSystem.Colors.surface)
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(DesignSystem.Colors.background, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear { vm.load() }
    }

    private func toggle(_ label: String, icon: String, binding: Binding<Bool>) -> some View {
        Toggle(isOn: binding) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: icon)
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .frame(width: 24)
                Text(label)
                    .font(DesignSystem.Typography.body())
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
            }
        }
        .tint(DesignSystem.Colors.accent)
        .onChange(of: binding.wrappedValue) { _, _ in vm.save() }
    }
}
