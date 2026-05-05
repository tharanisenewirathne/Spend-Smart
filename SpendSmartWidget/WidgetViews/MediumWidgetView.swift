import SwiftUI
import WidgetKit

struct MediumWidgetView: View {
    let entry: SpendSmartEntry

    var body: some View {
        HStack(spacing: 12) {
            leftColumn
            Divider()
                .background(Color(hex: "#1E293B"))
            rightColumn
        }
        .padding(12)
    }

    private var leftColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "wallet.bifold.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(Color(hex: "#22C55E"))
                Text("SpendSmart")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color(hex: "#94A3B8"))
            }

            Spacer()

            VStack(alignment: .leading, spacing: 2) {
                Text("Spent")
                    .font(.system(size: 11))
                    .foregroundStyle(Color(hex: "#64748B"))
                Text(entry.formatted(entry.monthlySpending))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: "#EF4444"))
                    .minimumScaleFactor(0.7)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Budget Left")
                    .font(.system(size: 11))
                    .foregroundStyle(Color(hex: "#64748B"))
                Text(entry.formatted(entry.remainingBudget))
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(hex: "#22C55E"))
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var rightColumn: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Monthly")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color(hex: "#94A3B8"))

            progressRow(label: "Budget", value: entry.balanceProgress, color: Color(hex: "#22C55E"))

            let incomeUsed = entry.monthlyBudget > 0 ? min(1.0, entry.monthlySpending / entry.monthlyIncome) : 0
            progressRow(label: "Income", value: incomeUsed, color: Color(hex: "#3B82F6"))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func progressRow(label: String, value: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label).font(.system(size: 10)).foregroundStyle(Color(hex: "#64748B"))
                Spacer()
                Text("\(Int(value * 100))%").font(.system(size: 10)).foregroundStyle(Color(hex: "#94A3B8"))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(hex: "#1E293B")).frame(height: 5)
                    Capsule().fill(value >= 1 ? Color(hex: "#EF4444") : color)
                        .frame(width: geo.size.width * CGFloat(value), height: 5)
                }
            }
            .frame(height: 5)
        }
    }
}
