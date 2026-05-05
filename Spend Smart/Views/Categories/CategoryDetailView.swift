import SwiftUI
import Charts

struct CategoryDetailView: View {
    let category: Category
    @State private var vm = CategoryViewModel()
    @State private var budgetText = ""
    @State private var showBudgetEdit = false

    private var spent: Double { vm.monthlySpent(for: category) }
    private var budgetLimit: Double { category.budget?.monthlyLimit ?? 0 }
    private var pct: Double { budgetLimit > 0 ? min(1.0, spent / budgetLimit) : 0 }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: DesignSystem.Spacing.lg) {
                    categoryHeader
                    if budgetLimit > 0 { budgetProgress }
                    trendChart
                    recentTransactions
                    Spacer().frame(height: 60)
                }
                .padding(DesignSystem.Spacing.md)
            }
        }
        .navigationTitle(category.name ?? "")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(DesignSystem.Colors.background, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(budgetLimit > 0 ? "Edit Budget" : "Set Budget") {
                    budgetText = budgetLimit > 0 ? String(format: "%.2f", budgetLimit) : ""
                    showBudgetEdit = true
                }
                .foregroundStyle(DesignSystem.Colors.accent)
            }
        }
        .sheet(isPresented: $showBudgetEdit) {
            budgetSheet
        }
        .onAppear { vm.fetch() }
    }

    private var categoryHeader: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            ZStack {
                Circle()
                    .fill(Color(hex: category.colorHex ?? "#4CAF50").opacity(0.2))
                    .frame(width: 64, height: 64)
                Image(systemName: category.iconName ?? "tag")
                    .font(.system(size: 28))
                    .foregroundStyle(Color(hex: category.colorHex ?? "#4CAF50"))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(CurrencyService.shared.format(amount: spent))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Text("spent this month")
                    .font(DesignSystem.Typography.caption())
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            Spacer()
        }
    }

    private var budgetProgress: some View {
        SSCard {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                HStack {
                    Text("Monthly Budget")
                        .font(DesignSystem.Typography.cardTitle())
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                    Spacer()
                    Text("\(Int(pct * 100))%")
                        .font(DesignSystem.Typography.cardTitle())
                        .foregroundStyle(pct >= 1 ? DesignSystem.Colors.expense : DesignSystem.Colors.accent)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(DesignSystem.Colors.surfaceElevated)
                            .frame(height: 10)
                        RoundedRectangle(cornerRadius: 6)
                            .fill(pct >= 1 ? DesignSystem.Colors.expense : Color(hex: category.colorHex ?? "#4CAF50"))
                            .frame(width: geo.size.width * CGFloat(pct), height: 10)
                    }
                }
                .frame(height: 10)

                HStack {
                    Text(CurrencyService.shared.format(amount: spent))
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                    Spacer()
                    Text(CurrencyService.shared.format(amount: budgetLimit))
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
            }
        }
    }

    private var trendChart: some View {
        SSCard {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                Text("30-Day Trend")
                    .font(DesignSystem.Typography.sectionHeader())
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Chart(trendData(), id: \.0) { day, amt in
                    LineMark(
                        x: .value("Day", day),
                        y: .value("Amount", amt)
                    )
                    .foregroundStyle(Color(hex: category.colorHex ?? "#4CAF50"))
                    .interpolationMethod(.catmullRom)

                    AreaMark(
                        x: .value("Day", day),
                        y: .value("Amount", amt)
                    )
                    .foregroundStyle(Color(hex: category.colorHex ?? "#4CAF50").opacity(0.15))
                }
                .frame(height: 120)
                .chartXAxis {
                    AxisMarks(values: .stride(by: 7)) { value in
                        AxisValueLabel {
                            Text("\(value.index * 7 + 1)")
                                .font(DesignSystem.Typography.caption())
                                .foregroundStyle(DesignSystem.Colors.textTertiary)
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks { value in
                        AxisValueLabel {
                            if let v = value.as(Double.self) {
                                Text(CurrencyService.shared.format(amount: v))
                                    .font(DesignSystem.Typography.caption())
                                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                            }
                        }
                    }
                }
            }
        }
    }

    private var recentTransactions: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("Recent Transactions")
                .font(DesignSystem.Typography.sectionHeader())
                .foregroundStyle(DesignSystem.Colors.textPrimary)

            let txns = (category.transactions as? Set<Transaction>)?
                .sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
                .prefix(5) ?? []

            if txns.isEmpty {
                Text("No transactions yet.")
                    .font(DesignSystem.Typography.caption())
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            } else {
                ForEach(Array(txns)) { txn in
                    NavigationLink { TransactionDetailView(transaction: txn) } label: {
                        RecentTransactionRow(transaction: txn)
                    }
                }
            }
        }
    }

    private func trendData() -> [(Int, Double)] {
        let cal = Calendar.current
        let now = Date()
        var result: [(Int, Double)] = []
        for i in 0..<30 {
            let d = cal.date(byAdding: .day, value: -29 + i, to: now)!
            let start = cal.startOfDay(for: d)
            let end = cal.date(byAdding: .day, value: 1, to: start)!
            let txns = (category.transactions as? Set<Transaction>) ?? []
            let amt = txns.filter { t in
                guard let date = t.date, t.type == "expense" else { return false }
                return date >= start && date < end
            }.reduce(0) { $0 + $1.amount }
            result.append((i + 1, amt))
        }
        return result
    }

    private var budgetSheet: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background.ignoresSafeArea()

                VStack(spacing: DesignSystem.Spacing.lg) {
                    SSTextField(
                        placeholder: "Monthly budget amount",
                        text: $budgetText,
                        keyboardType: .decimalPad
                    )

                    SSButton("Save Budget") {
                        if let limit = Double(budgetText), limit > 0 {
                            vm.setBudget(for: category, monthlyLimit: limit)
                        }
                        showBudgetEdit = false
                    }

                    if budgetLimit > 0 {
                        Button("Remove Budget") {
                            vm.removeBudget(from: category)
                            showBudgetEdit = false
                        }
                        .font(DesignSystem.Typography.body())
                        .foregroundStyle(DesignSystem.Colors.expense)
                    }

                    Spacer()
                }
                .padding(DesignSystem.Spacing.md)
            }
            .navigationTitle("Set Budget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showBudgetEdit = false }
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
