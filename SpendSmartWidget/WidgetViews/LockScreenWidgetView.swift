import SwiftUI
import WidgetKit

struct LockScreenWidgetView: View {
    let entry: SpendSmartEntry

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "wallet.bifold.fill")
                .font(.system(size: 14, weight: .medium))
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.formatted(entry.monthlySpending) + " spent")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                Text(entry.formatted(entry.remainingBudget) + " left")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(Int(entry.balanceProgress * 100))%")
                .font(.system(size: 14, weight: .bold, design: .rounded))
        }
    }
}
