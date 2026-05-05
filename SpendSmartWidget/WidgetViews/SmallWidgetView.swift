import SwiftUI
import WidgetKit

struct SmallWidgetView: View {
    let entry: SpendSmartEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "wallet.bifold.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Color(hex: "#22C55E"))
                Text("Today")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(hex: "#94A3B8"))
            }

            Spacer()

            Text(entry.formatted(entry.todaySpending))
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.7)

            Text("spent today")
                .font(.system(size: 11))
                .foregroundStyle(Color(hex: "#64748B"))

            Spacer()

            progressRing
        }
        .padding(12)
    }

    private var progressRing: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color(hex: "#1E293B"))
                    .frame(height: 6)
                Capsule()
                    .fill(entry.balanceProgress >= 1 ? Color(hex: "#EF4444") : Color(hex: "#22C55E"))
                    .frame(width: geo.size.width * CGFloat(entry.balanceProgress), height: 6)
            }
        }
        .frame(height: 6)
    }
}
