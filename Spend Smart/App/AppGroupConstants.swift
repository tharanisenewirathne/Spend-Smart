import Foundation

enum AppGroupConstants {
    static let suiteName = "group.com.spendsmart.app"

    enum Keys {
        static let todaySpending        = "todaySpending"
        static let monthlyBudgetTotal   = "monthlyBudgetTotal"
        static let monthlySpendingTotal = "monthlySpendingTotal"
        static let monthlyIncomeTotal   = "monthlyIncomeTotal"
        static let topCategories        = "topCategories"
        static let selectedCurrency     = "selectedCurrency"
        static let lastUpdated          = "lastUpdated"
    }

    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }
}
