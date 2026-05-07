import XCTest
@testable import Spend_Smart

final class ModelTests: XCTestCase {

    // MARK: - BudgetDisplayItem

    func test_budgetDisplayItem_percentUsed_zero_when_nothing_spent() {
        let item = makeBudget(limit: 500, used: 0)
        XCTAssertEqual(item.percentUsed, 0.0, accuracy: 0.001)
    }

    func test_budgetDisplayItem_percentUsed_half() {
        let item = makeBudget(limit: 200, used: 100)
        XCTAssertEqual(item.percentUsed, 0.5, accuracy: 0.001)
    }

    func test_budgetDisplayItem_percentUsed_exactly_full() {
        let item = makeBudget(limit: 300, used: 300)
        XCTAssertEqual(item.percentUsed, 1.0, accuracy: 0.001)
    }

    func test_budgetDisplayItem_percentUsed_clamped_at_1_when_over() {
        let item = makeBudget(limit: 100, used: 250)
        XCTAssertEqual(item.percentUsed, 1.0, accuracy: 0.001)
    }

    func test_budgetDisplayItem_percentUsed_zero_when_limit_is_zero() {
        let item = makeBudget(limit: 0, used: 50)
        XCTAssertEqual(item.percentUsed, 0.0, accuracy: 0.001)
    }

    func test_budgetDisplayItem_amountRemaining_correct() {
        let item = makeBudget(limit: 400, used: 150)
        XCTAssertEqual(item.amountRemaining, 250, accuracy: 0.001)
    }

    func test_budgetDisplayItem_amountRemaining_zero_when_overBudget() {
        let item = makeBudget(limit: 100, used: 150)
        XCTAssertEqual(item.amountRemaining, 0, accuracy: 0.001)
    }

    func test_budgetDisplayItem_isOverBudget_false_when_under() {
        XCTAssertFalse(makeBudget(limit: 200, used: 199).isOverBudget)
    }

    func test_budgetDisplayItem_isOverBudget_false_at_exactly_limit() {
        XCTAssertFalse(makeBudget(limit: 200, used: 200).isOverBudget)
    }

    func test_budgetDisplayItem_isOverBudget_true_when_over() {
        XCTAssertTrue(makeBudget(limit: 100, used: 100.01).isOverBudget)
    }

    // MARK: - TransactionType

    func test_transactionType_rawValues() {
        XCTAssertEqual(TransactionType.expense.rawValue, "expense")
        XCTAssertEqual(TransactionType.income.rawValue,  "income")
    }

    func test_transactionType_labels() {
        XCTAssertEqual(TransactionType.expense.label, "Expense")
        XCTAssertEqual(TransactionType.income.label,  "Income")
    }

    func test_transactionType_signs() {
        XCTAssertEqual(TransactionType.expense.sign, "-")
        XCTAssertEqual(TransactionType.income.sign,  "+")
    }

    func test_transactionType_allCases_count() {
        XCTAssertEqual(TransactionType.allCases.count, 2)
    }

    func test_transactionType_init_from_rawValue() {
        XCTAssertEqual(TransactionType(rawValue: "expense"), .expense)
        XCTAssertEqual(TransactionType(rawValue: "income"),  .income)
        XCTAssertNil(TransactionType(rawValue: "unknown"))
    }

    // MARK: - PaymentType

    func test_paymentType_rawValues() {
        XCTAssertEqual(PaymentType.cash.rawValue,     "Cash")
        XCTAssertEqual(PaymentType.card.rawValue,     "Card")
        XCTAssertEqual(PaymentType.transfer.rawValue, "Transfer")
    }

    func test_paymentType_allCases_count() {
        XCTAssertEqual(PaymentType.allCases.count, 3)
    }

    func test_paymentType_icons_are_non_empty() {
        for pt in PaymentType.allCases {
            XCTAssertFalse(pt.icon.isEmpty, "\(pt.rawValue) icon should not be empty")
        }
    }

    // MARK: - AppError

    func test_appError_authFailure_description() {
        let err = AppError.authFailure("Bad credentials")
        XCTAssertEqual(err.errorDescription, "Bad credentials")
    }

    func test_appError_locationDenied_description() {
        let err = AppError.locationDenied
        XCTAssertEqual(err.errorDescription, "Location access was denied. Enable it in Settings.")
    }

    func test_appError_biometricUnavailable_description() {
        let err = AppError.biometricUnavailable
        XCTAssertEqual(err.errorDescription, "Biometric authentication is not available.")
    }

    // MARK: - CurrencyItem

    func test_currencyItem_all_is_non_empty() {
        XCTAssertGreaterThan(CurrencyItem.all.count, 50, "Expected at least 50 currency items")
    }

    func test_currencyItem_lookup_USD() {
        let item = CurrencyItem.item(for: "USD")
        XCTAssertEqual(item.code, "USD")
        XCTAssertFalse(item.name.isEmpty)
        XCTAssertFalse(item.symbol.isEmpty)
    }

    func test_currencyItem_lookup_EUR() {
        let item = CurrencyItem.item(for: "EUR")
        XCTAssertEqual(item.code, "EUR")
    }

    func test_currencyItem_fallback_for_unknown_code() {
        let item = CurrencyItem.item(for: "XYZ_FAKE")
        XCTAssertEqual(item.code,   "XYZ_FAKE")
        XCTAssertEqual(item.name,   "XYZ_FAKE")
        XCTAssertEqual(item.symbol, "XYZ_FAKE")
    }

    func test_currencyItem_all_are_sorted_by_code() {
        let codes = CurrencyItem.all.map(\.code)
        XCTAssertEqual(codes, codes.sorted())
    }

    // MARK: - Helpers

    private func makeBudget(limit: Double, used: Double) -> BudgetDisplayItem {
        BudgetDisplayItem(
            id: UUID(),
            categoryName: "Test",
            categoryIcon: "tag",
            categoryColorHex: "#4CAF50",
            monthlyLimit: limit,
            amountUsed: used,
            month: Date()
        )
    }
}
