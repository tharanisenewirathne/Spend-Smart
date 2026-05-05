import SwiftUI

struct DashboardView: View {
    @Binding var showAddTransaction: Bool
    @State private var vm = DashboardViewModel()
    @State private var showHistory = false

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        if h < 12 { return "Good Morning" }
        if h < 17 { return "Good Afternoon" }
        return "Good Evening"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                        headerRow
                        if !vm.overBudgetCategories.isEmpty { overBudgetBanner }
                        balanceSummaryCard
                        budgetSection
                        recentSection
                        Spacer().frame(height: 100)
                    }
                    .padding(.horizontal, DesignSystem.Spacing.md)
                    .padding(.top, DesignSystem.Spacing.md)
                }
                .refreshable { vm.refresh() }
            }
            .navigationDestination(isPresented: $showHistory) {
                TransactionHistoryView()
            }
        }
        .onAppear { vm.refresh() }
    }

    private var headerRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(greeting), \(vm.userName.components(separatedBy: " ").first ?? vm.userName) 👋")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
            }
            Spacer()
            Button {
                // future: notification center
            } label: {
                Image(systemName: "bell")
                    .font(.system(size: 20))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
        }
    }

    private var overBudgetBanner: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(DesignSystem.Colors.warning)
            Text("Over budget: \(vm.overBudgetCategories.joined(separator: ", "))")
                .font(DesignSystem.Typography.caption())
                .foregroundStyle(DesignSystem.Colors.textPrimary)
            Spacer()
        }
        .padding(DesignSystem.Spacing.sm)
        .background(DesignSystem.Colors.warning.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.small))
    }

    private var balanceSummaryCard: some View {
        BalanceSummaryCard(
            totalBalance: vm.totalBalance,
            monthlyIncome: vm.monthlyIncome,
            monthlyExpense: vm.monthlyExpense
        )
    }

    private var budgetSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack {
                Text("Budget Overview")
                    .font(DesignSystem.Typography.sectionHeader())
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Spacer()
                NavigationLink("See All") {
                    CategoriesView()
                }
                .font(DesignSystem.Typography.body())
                .foregroundStyle(DesignSystem.Colors.accent)
            }

            if vm.budgetItems.isEmpty {
                SSCard {
                    Text("No budgets set. Tap Categories to add one.")
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
            } else {
                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible())],
                    spacing: DesignSystem.Spacing.sm
                ) {
                    ForEach(vm.budgetItems.prefix(4)) { item in
                        BudgetOverviewCard(item: item)
                    }
                }
            }
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack {
                Text("Recent Transactions")
                    .font(DesignSystem.Typography.sectionHeader())
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Spacer()
                Button {
                    showHistory = true
                } label: {
                    HStack(spacing: 2) {
                        Text("See All")
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12))
                    }
                    .font(DesignSystem.Typography.body())
                    .foregroundStyle(DesignSystem.Colors.accent)
                }
            }

            if vm.recentTransactions.isEmpty {
                SSCard {
                    EmptyStateView(
                        icon: "tray",
                        title: "No Transactions",
                        subtitle: "Tap + to log your first transaction"
                    )
                }
            } else {
                VStack(spacing: DesignSystem.Spacing.sm) {
                    ForEach(vm.recentTransactions) { txn in
                        NavigationLink {
                            TransactionDetailView(transaction: txn)
                        } label: {
                            RecentTransactionRow(transaction: txn)
                        }
                    }
                }
            }
        }
    }
}
