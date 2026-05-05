import AppIntents
import Foundation

struct LogExpenseIntent: AppIntent {
    static let title: LocalizedStringResource = "Log an Expense"
    static let description = IntentDescription(
        "Quickly log an expense in SpendSmart.",
        categoryName: "Finance"
    )
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Amount", description: "The expense amount")
    var amount: Double

    @Parameter(title: "Category", description: "Expense category", default: "Other")
    var categoryName: String

    @Parameter(title: "Note", description: "Optional note")
    var note: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Log \(\.$amount) for \(\.$categoryName)") {
            \.$note
        }
    }

    @MainActor
    func perform() async throws -> some ProvidesDialog {
        let defaults = AppGroupConstants.sharedDefaults

        var pending = defaults.array(forKey: "pendingSiriTransactions") as? [[String: Any]] ?? []
        let entry: [String: Any] = [
            "amount": amount,
            "categoryName": categoryName,
            "note": note ?? "",
            "date": Date().timeIntervalSince1970,
            "type": "expense"
        ]
        pending.append(entry)
        defaults.set(pending, forKey: "pendingSiriTransactions")

        let currencyCode = defaults.string(forKey: AppGroupConstants.Keys.selectedCurrency) ?? "USD"
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.currencyCode = currencyCode
        let formatted = fmt.string(from: NSNumber(value: amount)) ?? "\(amount)"
        return .result(dialog: "Logged \(formatted) for \(categoryName) in SpendSmart.")
    }
}

struct SpendSmartShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogExpenseIntent(),
            phrases: [
                "Log expense in \(.applicationName)",
                "Add expense in \(.applicationName)",
                "Record spending in \(.applicationName)"
            ],
            shortTitle: "Log Expense",
            systemImageName: "dollarsign.circle.fill"
        )
    }
}
