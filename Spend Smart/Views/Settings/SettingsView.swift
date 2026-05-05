import SwiftUI
import PhotosUI

struct SettingsView: View {
    @State private var vm = SettingsViewModel()
    @State private var showCurrencyPicker = false
    @State private var showClearAlert = false
    @State private var showProfile = false
    @State private var exportURL: URL?
    @State private var selectedPhoto: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background.ignoresSafeArea()

                List {
                    profileSection
                    securitySection
                    preferencesSection
                    notificationsSection
                    dataSection
                    aboutSection
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(DesignSystem.Colors.background, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .sheet(isPresented: $showCurrencyPicker) {
                CurrencySelectorView(selectedCode: $vm.selectedCurrencyCode)
                    .onDisappear { vm.save() }
            }
            .sheet(isPresented: $showProfile) {
                ProfileEditView(vm: vm)
            }
            .sheet(isPresented: Binding(get: { exportURL != nil }, set: { if !$0 { exportURL = nil } })) {
                if let url = exportURL {
                    ShareLink(item: url, subject: Text("SpendSmart Export"), message: Text("Your transaction history."))
                }
            }
            .alert("Clear All Data?", isPresented: $showClearAlert) {
                Button("Clear", role: .destructive) {
                    CoreDataStack.shared.deleteAllData()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This permanently deletes all transactions, categories and budgets.")
            }
        }
        .onAppear { vm.load() }
    }

    private var profileSection: some View {
        Section {
            Button { showProfile = true } label: {
                HStack(spacing: DesignSystem.Spacing.md) {
                    Group {
                        if let data = vm.avatarData, let img = UIImage(data: data) {
                            Image(uiImage: img)
                                .resizable().scaledToFill()
                                .frame(width: 52, height: 52)
                                .clipShape(Circle())
                        } else {
                            ZStack {
                                Circle().fill(DesignSystem.Colors.accent)
                                    .frame(width: 52, height: 52)
                                Image(systemName: "person.fill")
                                    .font(.system(size: 22))
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(vm.fullName.isEmpty ? "Set up profile" : vm.fullName)
                            .font(DesignSystem.Typography.cardTitle())
                            .foregroundStyle(DesignSystem.Colors.textPrimary)
                        Text(vm.email.isEmpty ? "Tap to edit" : vm.email)
                            .font(DesignSystem.Typography.caption())
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13))
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }
            }
            .listRowBackground(DesignSystem.Colors.surface)
        }
    }

    private var securitySection: some View {
        Section(header: sectionHeader("SECURITY")) {
            settingsToggle("Face ID Lock", icon: "faceid", isOn: $vm.biometricEnabled) {
                vm.save()
            }
            settingsToggle("Lock on Background", icon: "lock.rotation", isOn: $vm.lockOnBackground) {
                vm.save()
            }
        }
        .listRowBackground(DesignSystem.Colors.surface)
    }

    private var preferencesSection: some View {
        Section(header: sectionHeader("PREFERENCES")) {
            Button { showCurrencyPicker = true } label: {
                settingsRow(icon: "dollarsign.circle.fill", label: "Currency", value: vm.selectedCurrencyCode, color: DesignSystem.Colors.accent)
            }
            .listRowBackground(DesignSystem.Colors.surface)
        }
    }

    private var notificationsSection: some View {
        Section(header: sectionHeader("NOTIFICATIONS")) {
            settingsToggle("Budget Alerts (80%)", icon: "bell.badge", isOn: $vm.notifyBudgetAlert) { vm.save() }
            settingsToggle("Overspend Alerts", icon: "exclamationmark.triangle", isOn: $vm.notifyOverspend) { vm.save() }
            settingsToggle("Weekly Summary", icon: "calendar.badge.clock", isOn: $vm.notifyWeeklySummary) { vm.save() }
            settingsToggle("Bill Reminders", icon: "doc.text.fill", isOn: $vm.notifyBillReminder) { vm.save() }
            settingsToggle("Monthly Report", icon: "chart.bar.doc.horizontal", isOn: $vm.notifyMonthlyReport) { vm.save() }
        }
        .listRowBackground(DesignSystem.Colors.surface)
    }

    private var dataSection: some View {
        Section(header: sectionHeader("DATA")) {
            Button { exportCSV() } label: {
                settingsRow(icon: "arrow.up.doc.fill", label: "Export as CSV", value: nil, color: DesignSystem.Colors.accent)
            }
            .listRowBackground(DesignSystem.Colors.surface)

            Button(role: .destructive) { showClearAlert = true } label: {
                HStack {
                    Image(systemName: "trash.fill")
                        .foregroundStyle(DesignSystem.Colors.expense)
                    Text("Clear All Data")
                        .foregroundStyle(DesignSystem.Colors.expense)
                }
            }
            .listRowBackground(DesignSystem.Colors.surface)
        }
    }

    private var aboutSection: some View {
        Section(header: sectionHeader("ABOUT")) {
            settingsRowStatic(icon: "star.fill", label: "Rate SpendSmart", color: DesignSystem.Colors.warning)
            settingsRowStatic(icon: "hand.raised.fill", label: "Privacy Policy", color: DesignSystem.Colors.accent)
            settingsRowStatic(icon: "doc.text.fill", label: "Terms of Service", color: DesignSystem.Colors.textSecondary)

            HStack {
                Text("Version 1.0.0")
                    .font(DesignSystem.Typography.caption())
                    .foregroundStyle(DesignSystem.Colors.textTertiary)
            }
            .listRowBackground(DesignSystem.Colors.surface)

            Button(role: .destructive) {
                vm.signOut()
            } label: {
                HStack {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                    Text("Sign Out")
                }
                .foregroundStyle(DesignSystem.Colors.expense)
            }
            .listRowBackground(DesignSystem.Colors.surface)
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(DesignSystem.Typography.caption())
            .foregroundStyle(DesignSystem.Colors.textTertiary)
            .textCase(nil)
    }

    private func settingsToggle(_ label: String, icon: String, isOn: Binding<Bool>, onChange: @escaping () -> Void) -> some View {
        Toggle(isOn: isOn) {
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
        .onChange(of: isOn.wrappedValue) { _, _ in onChange() }
        .listRowBackground(DesignSystem.Colors.surface)
    }

    private func settingsRow(icon: String, label: String, value: String?, color: Color) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 24)
            Text(label)
                .font(DesignSystem.Typography.body())
                .foregroundStyle(DesignSystem.Colors.textPrimary)
            Spacer()
            if let v = value {
                Text(v)
                    .font(DesignSystem.Typography.body())
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 13))
                .foregroundStyle(DesignSystem.Colors.textTertiary)
        }
    }

    private func settingsRowStatic(icon: String, label: String, color: Color) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 24)
            Text(label)
                .font(DesignSystem.Typography.body())
                .foregroundStyle(DesignSystem.Colors.textPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 13))
                .foregroundStyle(DesignSystem.Colors.textTertiary)
        }
        .listRowBackground(DesignSystem.Colors.surface)
    }

    private func exportCSV() {
        Task {
            exportURL = await ExportService.shared.exportTransactions()
        }
    }
}

