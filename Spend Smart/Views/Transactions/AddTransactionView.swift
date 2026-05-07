import SwiftUI

struct AddTransactionView: View {
    @Environment(\.dismiss) private var dismiss
    var existingTransaction: Transaction? = nil

    @State private var vm        = TransactionViewModel()
    @State private var categoryVM = CategoryViewModel()
    @State private var selectedType: TransactionType = .expense
    @State private var amountText  = ""
    @State private var selectedCategory: Category?
    @State private var note        = ""
    @State private var date        = Date()
    @State private var paymentType: PaymentType = .card
    @State private var showScanner = false
    @State private var showLocation = false
    @State private var locationName: String?
    @State private var latitude: Double?
    @State private var longitude: Double?
    @State private var receiptData: Data?
    @State private var errorMessage: String?

    private var isEditing: Bool { existingTransaction != nil }

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: DesignSystem.Spacing.lg) {
                        typeToggle
                        amountField
                        categorySection
                        noteField
                        dateField
                        paymentTypeRow
                        locationRow
                        receiptRow
                        saveButton
                        Spacer().frame(height: 40)
                    }
                    .padding(.horizontal, DesignSystem.Spacing.md)
                    .padding(.top, DesignSystem.Spacing.md)
                }
            }
            .navigationTitle(isEditing ? "Edit Transaction" : "Add Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                    }
                }
            }
            .sheet(isPresented: $showScanner) {
                ReceiptScannerView(
                    scannedAmount: Binding(
                        get: { nil },
                        set: { if let a = $0 { amountText = String(format: "%.2f", a) } }
                    ),
                    scannedImageData: $receiptData
                )
            }
            .sheet(isPresented: $showLocation) {
                LocationPickerView(
                    selectedLatitude: $latitude,
                    selectedLongitude: $longitude,
                    selectedName: $locationName
                )
            }
            .alert("Error", isPresented: .constant(errorMessage != nil)) {
                Button("OK") { errorMessage = nil }
            } message: { Text(errorMessage ?? "") }
        }
        .preferredColorScheme(.dark)
        .onAppear { populate() }
    }

    private var typeToggle: some View {
        HStack(spacing: 0) {
            ForEach(TransactionType.allCases) { type in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { selectedType = type }
                } label: {
                    Text(type.label)
                        .font(DesignSystem.Typography.cardTitle())
                        .foregroundStyle(selectedType == type ? .white : DesignSystem.Colors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            selectedType == type
                                ? (type == .expense ? DesignSystem.Colors.expense : DesignSystem.Colors.income)
                                : Color.clear
                        )
                        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium - 2))
                }
            }
        }
        .padding(4)
        .background(DesignSystem.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
    }

    private var amountField: some View {
        VStack(spacing: 6) {
            Text("Amount")
                .font(DesignSystem.Typography.caption())
                .foregroundStyle(DesignSystem.Colors.textSecondary)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(CurrencyService.shared.currentSymbol)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(selectedType.color)

                TextField("0.00", text: $amountText)
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .foregroundStyle(selectedType.color)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignSystem.Spacing.md)
        .background(DesignSystem.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.large))
    }

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Category")
                .font(DesignSystem.Typography.caption())
                .foregroundStyle(DesignSystem.Colors.textSecondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DesignSystem.Spacing.sm) {
                    ForEach(categoryVM.categories) { cat in
                        CategoryChip(
                            category: cat,
                            isSelected: selectedCategory?.id == cat.id
                        ) {
                            selectedCategory = cat
                        }
                    }
                }
                .padding(.horizontal, 2)
            }
        }
    }

    private var noteField: some View {
        SSTextField(placeholder: "What was this for?", text: $note)
    }

    private var dateField: some View {
        HStack {
            Image(systemName: "calendar")
                .foregroundStyle(DesignSystem.Colors.textSecondary)
            DatePicker("", selection: $date, displayedComponents: [.date, .hourAndMinute])
                .labelsHidden()
                .colorScheme(.dark)
            Spacer()
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, 14)
        .background(DesignSystem.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
    }

    private var paymentTypeRow: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ForEach(PaymentType.allCases) { pt in
                Button {
                    paymentType = pt
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: pt.icon).font(.system(size: 13))
                        Text(pt.rawValue).font(DesignSystem.Typography.chip())
                    }
                    .foregroundStyle(paymentType == pt ? .white : DesignSystem.Colors.textSecondary)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(paymentType == pt ? DesignSystem.Colors.accent : DesignSystem.Colors.surfaceElevated)
                    .clipShape(Capsule())
                }
            }
        }
    }

    private var locationRow: some View {
        Button { showLocation = true } label: {
            HStack {
                Image(systemName: "mappin.and.ellipse")
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                Text(locationName ?? "Add Location (Optional)")
                    .font(DesignSystem.Typography.body())
                    .foregroundStyle(locationName != nil ? DesignSystem.Colors.textPrimary : DesignSystem.Colors.textSecondary)
                Spacer()
                if locationName != nil {
                    Button { locationName = nil; latitude = nil; longitude = nil } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                    }
                }
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, 14)
            .background(DesignSystem.Colors.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
        }
    }

    private var receiptRow: some View {
        Button { showScanner = true } label: {
            HStack {
                Image(systemName: receiptData != nil ? "photo.fill" : "camera")
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                Text(receiptData != nil ? "Receipt attached" : "Scan Receipt (Optional)")
                    .font(DesignSystem.Typography.body())
                    .foregroundStyle(receiptData != nil ? DesignSystem.Colors.textPrimary : DesignSystem.Colors.textSecondary)
                Spacer()
                if receiptData != nil {
                    Button { receiptData = nil } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                    }
                }
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, 14)
            .background(DesignSystem.Colors.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
        }
    }

    private var saveButton: some View {
        SSButton(isEditing ? "Save Changes" : "Save \(selectedType.label)") {
            save()
        }
    }

    private func populate() {
        guard let txn = existingTransaction else {
            selectedCategory = categoryVM.categories.first
            return
        }
        selectedType        = TransactionType(rawValue: txn.type ?? "expense") ?? .expense
        amountText          = String(format: "%.2f", txn.amount)
        selectedCategory    = txn.category
        note                = txn.note ?? ""
        date                = txn.date ?? Date()
        paymentType         = PaymentType(rawValue: txn.paymentType ?? "") ?? .card
        locationName        = txn.locationName
        latitude            = txn.latitude == 0 ? nil : txn.latitude
        longitude           = txn.longitude == 0 ? nil : txn.longitude
        receiptData         = txn.receiptImageData
    }

    private func save() {
        let normalised = amountText
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: ",", with: ".")
        guard let amount = Double(normalised), amount > 0 else {
            errorMessage = "Please enter a valid amount."; return
        }
        guard let category = selectedCategory else {
            errorMessage = "Please select a category."; return
        }
        if let txn = existingTransaction {
            vm.updateTransaction(txn, amount: amount, type: selectedType, category: category, note: note.isEmpty ? nil : note, date: date, paymentType: paymentType)
        } else {
            vm.addTransaction(
                amount: amount,
                type: selectedType,
                category: category,
                note: note.isEmpty ? nil : note,
                date: date,
                paymentType: paymentType,
                latitude: latitude,
                longitude: longitude,
                locationName: locationName,
                receiptData: receiptData
            )
        }
        dismiss()
    }
}

struct CategoryChip: View {
    let category: Category
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: category.iconName ?? "tag")
                    .font(.system(size: 14))
                Text(category.name ?? "")
                    .font(DesignSystem.Typography.chip())
            }
            .foregroundStyle(isSelected ? .white : DesignSystem.Colors.textSecondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                isSelected
                    ? Color(hex: category.colorHex ?? "#4CAF50")
                    : DesignSystem.Colors.surfaceElevated
            )
            .clipShape(Capsule())
        }
    }
}
