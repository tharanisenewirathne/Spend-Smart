import WidgetKit
import Foundation

struct SpendSmartEntry: TimelineEntry {
    let date: Date
    let todaySpending:    Double
    let monthlySpending:  Double
    let monthlyBudget:    Double
    let monthlyIncome:    Double
    let currencyCode:     String

    static var placeholder: SpendSmartEntry {
        SpendSmartEntry(
            date: Date(),
            todaySpending: 45.50,
            monthlySpending: 1200.00,
            monthlyBudget: 2000.00,
            monthlyIncome: 5000.00,
            currencyCode: "USD"
        )
    }

    var balanceProgress: Double {
        guard monthlyBudget > 0 else { return 0 }
        return min(1.0, monthlySpending / monthlyBudget)
    }

    var remainingBudget: Double { max(0, monthlyBudget - monthlySpending) }

    func formatted(_ amount: Double) -> String {
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.currencyCode = currencyCode
        fmt.maximumFractionDigits = 2
        return fmt.string(from: NSNumber(value: amount)) ?? "\(amount)"
    }
}

struct SpendSmartProvider: TimelineProvider {
    func placeholder(in context: Context) -> SpendSmartEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (SpendSmartEntry) -> Void) {
        completion(entry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SpendSmartEntry>) -> Void) {
        let e = entry()
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
        completion(Timeline(entries: [e], policy: .after(nextUpdate)))
    }

    private func entry() -> SpendSmartEntry {
        let defaults = AppGroupConstants.sharedDefaults
        return SpendSmartEntry(
            date: Date(),
            todaySpending:   defaults.double(forKey: AppGroupConstants.Keys.todaySpending),
            monthlySpending: defaults.double(forKey: AppGroupConstants.Keys.monthlySpendingTotal),
            monthlyBudget:   defaults.double(forKey: AppGroupConstants.Keys.monthlyBudgetTotal),
            monthlyIncome:   defaults.double(forKey: AppGroupConstants.Keys.monthlyIncomeTotal),
            currencyCode:    defaults.string(forKey:  AppGroupConstants.Keys.selectedCurrency) ?? "USD"
        )
    }
}
