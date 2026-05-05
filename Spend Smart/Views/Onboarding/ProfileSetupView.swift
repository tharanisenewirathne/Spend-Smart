import SwiftUI
import PhotosUI

struct ProfileSetupView: View {
    @Binding var hasCompletedOnboarding: Bool
    @State private var fullName      = ""
    @State private var monthlyIncome = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var avatarImage: Image?
    @State private var avatarData: Data?
    @State private var selectedCurrencyCode = "USD"
    @State private var showCurrencyPicker = false
    @State private var errorMessage: String?
    @State private var currentStep = 0   // 0 = profile, 1 = budget

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            if currentStep == 0 {
                profileStep
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
            } else {
                budgetStep
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: currentStep)
        .sheet(isPresented: $showCurrencyPicker) {
            CurrencySelectorView(selectedCode: $selectedCurrencyCode)
        }
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK") { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
    }

    private var profileStep: some View {
        ScrollView {
            VStack(spacing: DesignSystem.Spacing.lg) {
                Spacer().frame(height: 40)

                Text("Set Up Your Profile")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    ZStack(alignment: .bottomTrailing) {
                        Group {
                            if let img = avatarImage {
                                img.resizable().scaledToFill()
                                    .frame(width: 100, height: 100)
                                    .clipShape(Circle())
                            } else {
                                ZStack {
                                    Circle().fill(DesignSystem.Colors.accent.opacity(0.2))
                                        .frame(width: 100, height: 100)
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 40))
                                        .foregroundStyle(DesignSystem.Colors.accent)
                                }
                            }
                        }
                        ZStack {
                            Circle().fill(DesignSystem.Colors.accent).frame(width: 28, height: 28)
                            Image(systemName: "camera.fill").font(.system(size: 14)).foregroundStyle(.white)
                        }
                    }
                }
                .onChange(of: selectedPhoto) { _, item in
                    Task {
                        if let data = try? await item?.loadTransferable(type: Data.self) {
                            avatarData = data
                            if let uiImage = UIImage(data: data) {
                                avatarImage = Image(uiImage: uiImage)
                            }
                        }
                    }
                }

                VStack(spacing: DesignSystem.Spacing.md) {
                    SSTextField(placeholder: "Your full name", text: $fullName)

                    Button {
                        showCurrencyPicker = true
                    } label: {
                        HStack {
                            Text("Currency")
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                            Spacer()
                            Text(selectedCurrencyCode)
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13))
                                .foregroundStyle(DesignSystem.Colors.textTertiary)
                        }
                        .padding(.horizontal, DesignSystem.Spacing.md)
                        .padding(.vertical, 14)
                        .background(DesignSystem.Colors.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
                    }
                }

                SSButton("Continue") {
                    guard !fullName.trimmingCharacters(in: .whitespaces).isEmpty else {
                        errorMessage = "Please enter your name."; return
                    }
                    currentStep = 1
                }

                Spacer().frame(height: 40)
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
        }
    }

    private var budgetStep: some View {
        ScrollView {
            VStack(spacing: DesignSystem.Spacing.lg) {
                Spacer().frame(height: 40)

                VStack(spacing: 6) {
                    Text("Monthly Income")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                    Text("This helps calculate your available budget")
                        .font(DesignSystem.Typography.body())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }

                SSTextField(
                    placeholder: "0.00",
                    text: $monthlyIncome,
                    keyboardType: .decimalPad
                )

                SSButton("Get Started") { saveAndComplete() }

                Button("Skip for now") { saveAndComplete(skipIncome: true) }
                    .font(DesignSystem.Typography.body())
                    .foregroundStyle(DesignSystem.Colors.textSecondary)

                Spacer().frame(height: 40)
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
        }
    }

    private func saveAndComplete(skipIncome: Bool = false) {
        let settings = CoreDataStack.shared.fetchUserSettings()
        settings.fullName = fullName
        settings.selectedCurrencyCode = selectedCurrencyCode
        if let data = avatarData { settings.avatarData = data }
        if !skipIncome, let income = Double(monthlyIncome) {
            settings.monthlyIncome = income
        }
        settings.hasCompletedOnboarding = true
        CurrencyService.shared.selectedCurrencyCode = selectedCurrencyCode
        CoreDataStack.shared.save()

        if let name = AuthService.shared.currentUserName, settings.fullName == nil || settings.fullName!.isEmpty {
            settings.fullName = name
        }

        hasCompletedOnboarding = true
    }
}
