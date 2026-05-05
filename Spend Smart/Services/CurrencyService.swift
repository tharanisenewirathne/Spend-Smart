import Foundation

final class CurrencyService {
    static let shared = CurrencyService()
    private init() {}

    var selectedCurrencyCode: String {
        get { CoreDataStack.shared.fetchUserSettings().selectedCurrencyCode ?? "USD" }
        set {
            let settings = CoreDataStack.shared.fetchUserSettings()
            settings.selectedCurrencyCode = newValue
            CoreDataStack.shared.save()
            AppGroupConstants.sharedDefaults.set(newValue, forKey: AppGroupConstants.Keys.selectedCurrency)
        }
    }

    var currentSymbol: String {
        CurrencyItem.item(for: selectedCurrencyCode).symbol
    }

    func format(amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = selectedCurrencyCode
        formatter.currencySymbol = currentSymbol
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter.string(from: NSNumber(value: amount)) ?? "\(currentSymbol)\(String(format: "%.2f", amount))"
    }

    func formatPlain(amount: Double) -> String {
        String(format: "%.2f", amount)
    }
}
