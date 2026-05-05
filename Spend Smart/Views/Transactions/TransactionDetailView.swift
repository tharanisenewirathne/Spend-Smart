import SwiftUI
import MapKit

struct TransactionDetailView: View {
    @Environment(\.dismiss) private var dismiss
    let transaction: Transaction
    @State private var showEdit = false
    @State private var showDeleteAlert = false
    @State private var vm = TransactionViewModel()

    private var isExpense: Bool { transaction.type == "expense" }
    private var hasLocation: Bool { transaction.latitude != 0 || transaction.longitude != 0 }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: DesignSystem.Spacing.lg) {
                    amountHeader
                    detailsCard
                    if hasLocation { locationCard }
                    if let data = transaction.receiptImageData { receiptCard(data: data) }
                    deleteButton
                    Spacer().frame(height: 60)
                }
                .padding(DesignSystem.Spacing.md)
            }
        }
        .navigationTitle("Transaction Detail")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(DesignSystem.Colors.background, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { showEdit = true }
                    .foregroundStyle(DesignSystem.Colors.accent)
            }
        }
        .sheet(isPresented: $showEdit) {
            AddTransactionView(existingTransaction: transaction)
        }
        .alert("Delete Transaction?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                vm.delete(transaction)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
    }

    private var amountHeader: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            ZStack {
                Circle()
                    .fill((Color(hex: transaction.category?.colorHex ?? "#4CAF50")).opacity(0.2))
                    .frame(width: 72, height: 72)
                Image(systemName: transaction.category?.iconName ?? "tag")
                    .font(.system(size: 30))
                    .foregroundStyle(Color(hex: transaction.category?.colorHex ?? "#4CAF50"))
            }

            Text("\(isExpense ? "-" : "+")\(CurrencyService.shared.format(amount: transaction.amount))")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundStyle(isExpense ? DesignSystem.Colors.expense : DesignSystem.Colors.income)

            Text(transaction.note ?? transaction.category?.name ?? "Transaction")
                .font(DesignSystem.Typography.cardTitle())
                .foregroundStyle(DesignSystem.Colors.textSecondary)
        }
        .padding(.top, DesignSystem.Spacing.md)
    }

    private var detailsCard: some View {
        SSCard {
            VStack(spacing: 0) {
                detailRow(icon: "tag", label: "Category",     value: transaction.category?.name ?? "—")
                Divider().background(DesignSystem.Colors.divider)
                detailRow(icon: "calendar", label: "Date",    value: transaction.date?.formatted(date: .long, time: .shortened) ?? "—")
                Divider().background(DesignSystem.Colors.divider)
                detailRow(icon: transaction.type == "expense" ? "arrow.down.left" : "arrow.up.right",
                          label: "Type",
                          value: isExpense ? "Expense" : "Income")
                if let pt = transaction.paymentType {
                    Divider().background(DesignSystem.Colors.divider)
                    detailRow(icon: "creditcard", label: "Payment", value: pt)
                }
                if let note = transaction.note, !note.isEmpty {
                    Divider().background(DesignSystem.Colors.divider)
                    detailRow(icon: "note.text", label: "Note", value: note)
                }
            }
        }
    }

    private func detailRow(icon: String, label: String, value: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(DesignSystem.Colors.accent)
                .frame(width: 24)
            Text(label)
                .font(DesignSystem.Typography.body())
                .foregroundStyle(DesignSystem.Colors.textSecondary)
            Spacer()
            Text(value)
                .font(DesignSystem.Typography.body())
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 12)
    }

    private var locationCard: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Location")
                .font(DesignSystem.Typography.sectionHeader())
                .foregroundStyle(DesignSystem.Colors.textPrimary)

            let coord = CLLocationCoordinate2D(latitude: transaction.latitude, longitude: transaction.longitude)
            let region = MKCoordinateRegion(center: coord, span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01))

            Map(initialPosition: .region(region)) {
                Marker(transaction.locationName ?? "Transaction", coordinate: coord)
                    .tint(DesignSystem.Colors.accent)
            }
            .frame(height: 180)
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.large))

            if let name = transaction.locationName {
                HStack(spacing: 6) {
                    Image(systemName: "mappin.circle.fill")
                        .foregroundStyle(DesignSystem.Colors.accent)
                    Text(name)
                        .font(DesignSystem.Typography.body())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
            }
        }
    }

    private func receiptCard(data: Data) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Receipt")
                .font(DesignSystem.Typography.sectionHeader())
                .foregroundStyle(DesignSystem.Colors.textPrimary)
            if let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.large))
            }
        }
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            showDeleteAlert = true
        } label: {
            HStack {
                Image(systemName: "trash")
                Text("Delete Transaction")
                    .font(DesignSystem.Typography.cardTitle())
            }
            .foregroundStyle(DesignSystem.Colors.expense)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(DesignSystem.Colors.expense.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
        }
    }
}
