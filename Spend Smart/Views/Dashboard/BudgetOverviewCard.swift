import SwiftUI

struct BudgetOverviewCard: View {
    let item: BudgetDisplayItem

    private var progressColor: Color {
        if item.isOverBudget           { return DesignSystem.Colors.expense }
        if item.percentUsed >= 0.8     { return DesignSystem.Colors.warning }
        return item.categoryColor
    }

    var body: some View {
        SSCard {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                HStack(spacing: 6) {
                    Image(systemName: item.categoryIcon)
                        .font(.system(size: 16))
                        .foregroundStyle(item.categoryColor)
                    Text(item.categoryName)
                        .font(DesignSystem.Typography.cardTitle())
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(DesignSystem.Colors.surfaceElevated)
                            .frame(height: 6)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(progressColor)
                            .frame(width: geo.size.width * CGFloat(item.percentUsed), height: 6)
                    }
                }
                .frame(height: 6)

                Text("\(CurrencyService.shared.format(amount: item.amountUsed)) of \(CurrencyService.shared.format(amount: item.monthlyLimit))")
                    .font(DesignSystem.Typography.caption())
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
        }
    }
}

struct RecentTransactionRow: View {
    let transaction: Transaction

    var body: some View {
        SSCard {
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
                    Text(transaction.date?.formatted(date: .omitted, time: .shortened) ?? "")
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }

                Spacer()

                let isExpense = transaction.type == "expense"
                Text("\(isExpense ? "-" : "+")\(CurrencyService.shared.format(amount: transaction.amount))")
                    .font(DesignSystem.Typography.transactionAmount())
                    .foregroundStyle(isExpense ? DesignSystem.Colors.expense : DesignSystem.Colors.income)
            }
        }
    }
}
