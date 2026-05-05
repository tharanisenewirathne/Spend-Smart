import SwiftUI

struct TransactionHistoryView: View {
    @State private var vm = TransactionViewModel()
    @State private var showAdd = false
    @State private var categoryVM = CategoryViewModel()

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                searchBar
                categoryFilter
                    .padding(.vertical, DesignSystem.Spacing.sm)

                if vm.grouped.isEmpty {
                    Spacer()
                    EmptyStateView(
                        icon: "tray",
                        title: "No Transactions",
                        subtitle: "Tap + to add your first transaction"
                    )
                    Spacer()
                } else {
                    transactionList
                }
            }

            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button {
                        showAdd = true
                    } label: {
                        ZStack {
                            Circle()
                                .fill(DesignSystem.Colors.accent)
                                .frame(width: 56, height: 56)
                                .shadow(color: DesignSystem.Colors.accent.opacity(0.4), radius: 8, y: 4)
                            Image(systemName: "plus")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(.white)
                        }
                    }
                    .padding(.trailing, DesignSystem.Spacing.lg)
                    .padding(.bottom, 100)
                }
            }
        }
        .navigationTitle("Transactions")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(DesignSystem.Colors.background, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .sheet(isPresented: $showAdd) {
            AddTransactionView()
                .onDisappear { vm.fetchAll() }
        }
        .onAppear { vm.fetchAll(); categoryVM.fetch() }
    }

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(DesignSystem.Colors.textSecondary)
            TextField("Search transactions...", text: $vm.searchText)
                .foregroundStyle(DesignSystem.Colors.textPrimary)
            if !vm.searchText.isEmpty {
                Button { vm.searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, 10)
        .background(DesignSystem.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.top, DesignSystem.Spacing.sm)
    }

    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                FilterChip(
                    label: "All",
                    isSelected: vm.selectedCategoryFilter == nil
                ) { vm.selectedCategoryFilter = nil }

                ForEach(categoryVM.categories) { cat in
                    FilterChip(
                        label: cat.name ?? "",
                        isSelected: vm.selectedCategoryFilter == cat.id
                    ) {
                        vm.selectedCategoryFilter = (vm.selectedCategoryFilter == cat.id) ? nil : cat.id
                    }
                }
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
        }
    }

    private var transactionList: some View {
        List {
            ForEach(vm.grouped, id: \.label) { group in
                Section(header:
                    Text(group.label)
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .textCase(nil)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 4, trailing: 16))
                ) {
                    ForEach(group.items) { txn in
                        NavigationLink {
                            TransactionDetailView(transaction: txn)
                                .onDisappear { vm.fetchAll() }
                        } label: {
                            TransactionListRow(transaction: txn)
                        }
                        .listRowBackground(DesignSystem.Colors.surface)
                        .listRowSeparator(.hidden)
                    }
                    .onDelete { offsets in
                        offsets.forEach { vm.delete(group.items[$0]) }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }
}

struct FilterChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(DesignSystem.Typography.chip())
                .foregroundStyle(isSelected ? .white : DesignSystem.Colors.textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isSelected ? DesignSystem.Colors.accent : DesignSystem.Colors.surfaceElevated)
                .clipShape(Capsule())
        }
    }
}

struct TransactionListRow: View {
    let transaction: Transaction
    private let timeFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "h:mm a"; return f
    }()

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ZStack {
                Circle()
                    .fill((Color(hex: transaction.category?.colorHex ?? "#4CAF50")).opacity(0.2))
                    .frame(width: 44, height: 44)
                Image(systemName: transaction.category?.iconName ?? "tag")
                    .font(.system(size: 18))
                    .foregroundStyle(Color(hex: transaction.category?.colorHex ?? "#4CAF50"))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.note ?? transaction.category?.name ?? "Transaction")
                    .font(DesignSystem.Typography.cardTitle())
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(transaction.category?.name ?? "")
                        .font(DesignSystem.Typography.caption())
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(DesignSystem.Colors.surfaceElevated)
                        .clipShape(Capsule())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                    Text(timeFormatter.string(from: transaction.date ?? Date()))
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
            }

            Spacer()

            let isExpense = transaction.type == "expense"
            Text("\(isExpense ? "-" : "+")\(CurrencyService.shared.format(amount: transaction.amount))")
                .font(DesignSystem.Typography.transactionAmount())
                .foregroundStyle(isExpense ? DesignSystem.Colors.expense : DesignSystem.Colors.income)
        }
        .padding(.vertical, 4)
    }
}
