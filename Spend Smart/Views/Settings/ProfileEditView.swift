import SwiftUI
import PhotosUI

struct ProfileEditView: View {
    @Environment(\.dismiss) private var dismiss
    let vm: SettingsViewModel
    @State private var name   = ""
    @State private var email  = ""
    @State private var income = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var avatarImage: Image?

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: DesignSystem.Spacing.lg) {
                        Spacer().frame(height: 20)

                        PhotosPicker(selection: $selectedPhoto, matching: .images) {
                            ZStack(alignment: .bottomTrailing) {
                                Group {
                                    if let img = avatarImage {
                                        img.resizable().scaledToFill()
                                            .frame(width: 90, height: 90)
                                            .clipShape(Circle())
                                    } else if let data = vm.avatarData, let uiImg = UIImage(data: data) {
                                        Image(uiImage: uiImg)
                                            .resizable().scaledToFill()
                                            .frame(width: 90, height: 90)
                                            .clipShape(Circle())
                                    } else {
                                        ZStack {
                                            Circle().fill(DesignSystem.Colors.accent)
                                                .frame(width: 90, height: 90)
                                            Image(systemName: "person.fill")
                                                .font(.system(size: 36))
                                                .foregroundStyle(.white)
                                        }
                                    }
                                }
                                ZStack {
                                    Circle().fill(DesignSystem.Colors.accent).frame(width: 26, height: 26)
                                    Image(systemName: "camera.fill").font(.system(size: 12)).foregroundStyle(.white)
                                }
                            }
                        }
                        .onChange(of: selectedPhoto) { _, item in
                            Task {
                                if let data = try? await item?.loadTransferable(type: Data.self) {
                                    vm.avatarData = data
                                    if let uiImg = UIImage(data: data) {
                                        avatarImage = Image(uiImage: uiImg)
                                    }
                                }
                            }
                        }

                        VStack(spacing: DesignSystem.Spacing.md) {
                            SSTextField(placeholder: "Full name", text: $name)
                            SSTextField(placeholder: "Email", text: $email, keyboardType: .emailAddress)
                            SSTextField(placeholder: "Monthly income", text: $income, keyboardType: .decimalPad)
                        }

                        SSButton("Save") {
                            vm.fullName = name
                            vm.email = email
                            if let inc = Double(income) { vm.monthlyIncome = inc }
                            vm.save()
                            dismiss()
                        }
                    }
                    .padding(DesignSystem.Spacing.md)
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            name   = vm.fullName
            email  = vm.email
            income = vm.monthlyIncome > 0 ? String(format: "%.2f", vm.monthlyIncome) : ""
        }
    }
}
