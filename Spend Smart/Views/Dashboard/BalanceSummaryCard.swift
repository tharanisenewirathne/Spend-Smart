import SwiftUI

struct BalanceSummaryCard: View {
    let totalBalance:   Double
    let monthlyIncome:  Double
    let monthlyExpense: Double

    var body: some View {
        SSCard {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                Text("Total Balance")
                    .font(DesignSystem.Typography.caption())
                    .foregroundStyle(DesignSystem.Colors.textSecondary)

                Text(CurrencyService.shared.format(amount: totalBalance))
                    .font(DesignSystem.Typography.balanceAmount())
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("This Month")
                    .font(DesignSystem.Typography.caption())
                    .foregroundStyle(DesignSystem.Colors.textSecondary)

                HStack(spacing: DesignSystem.Spacing.sm) {
                    pillView(
                        icon: "arrow.up.right",
                        label: "Income",
                        amount: monthlyIncome,
                        bg: DesignSystem.Colors.incomeCard,
                        fg: DesignSystem.Colors.income
                    )
                    pillView(
                        icon: "arrow.down.left",
                        label: "Expenses",
                        amount: monthlyExpense,
                        bg: DesignSystem.Colors.expenseCard,
                        fg: DesignSystem.Colors.expense
                    )
                }
            }
        }
    }

    private func pillView(icon: String, label: String, amount: Double, bg: Color, fg: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(fg)
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(DesignSystem.Typography.caption())
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                Text(CurrencyService.shared.format(amount: amount))
                    .font(DesignSystem.Typography.chip())
                    .foregroundStyle(fg)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(bg)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.small))
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
