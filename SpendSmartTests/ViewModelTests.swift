import XCTest
import CoreData
@testable import Spend_Smart


// All ViewModels use CoreDataStack.shared.viewContext which is main-thread-only.
// We run the whole suite on @MainActor so every test body executes on the main thread.
@MainActor
final class ViewModelTests: XCTestCase {

    private var stack: CoreDataStack { CoreDataStack.shared }
    private var ctx: NSManagedObjectContext { stack.viewContext }

    override func setUp() async throws {
        try await super.setUp()
        stack.deleteAllData()
        stack.seedDefaultCategories()
    }

    override func tearDown() async throws {
        stack.deleteAllData()
        try await super.tearDown()
    }

    // MARK: - TransactionViewModel – CRUD

    func test_addTransaction_increments_count() {
        let vm = TransactionViewModel()
        XCTAssertEqual(vm.transactions.count, 0)

        vm.addTransaction(
            amount: 25,
            type: .expense,
            category: firstCategory()!,
            note: "Lunch",
            date: Date(),
            paymentType: .cash,
            latitude: nil, longitude: nil, locationName: nil,
            receiptData: nil
        )
        XCTAssertEqual(vm.transactions.count, 1)
    }

    func test_addTransaction_stores_correct_values() {
        let vm   = TransactionViewModel()
        let cat  = firstCategory()!
        let date = Date()

        vm.addTransaction(
            amount: 99.99, type: .income, category: cat,
            note: "Salary", date: date, paymentType: .transfer,
            latitude: nil, longitude: nil, locationName: nil, receiptData: nil
        )

        let txn = vm.transactions.first!
        XCTAssertEqual(txn.amount,   99.99, accuracy: 0.001)
        XCTAssertEqual(txn.type,     "income")
        XCTAssertEqual(txn.note,     "Salary")
        XCTAssertEqual(txn.paymentType, "Transfer")
    }

    func test_addTransaction_note_nil_when_empty_string() {
        let vm = TransactionViewModel()
        vm.addTransaction(
            amount: 10, type: .expense, category: firstCategory()!,
            note: "", date: Date(), paymentType: nil,
            latitude: nil, longitude: nil, locationName: nil, receiptData: nil
        )
        XCTAssertNil(vm.transactions.first?.note, "Empty note should be stored as nil")
    }

    func test_updateTransaction_changes_amount() {
        let vm  = TransactionViewModel()
        let cat = firstCategory()!
        vm.addTransaction(amount: 10, type: .expense, category: cat, note: nil,
                          date: Date(), paymentType: .cash,
                          latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        let txn = vm.transactions.first!
        vm.updateTransaction(txn, amount: 55, type: .expense, category: cat,
                             note: "Updated", date: Date(), paymentType: .card)

        XCTAssertEqual(vm.transactions.first?.amount, 55, accuracy: 0.001)
        XCTAssertEqual(vm.transactions.first?.note,   "Updated")
    }

    func test_deleteTransaction_removes_it() {
        let vm = TransactionViewModel()
        vm.addTransaction(amount: 5, type: .expense, category: firstCategory()!,
                          note: nil, date: Date(), paymentType: nil,
                          latitude: nil, longitude: nil, locationName: nil, receiptData: nil)
        XCTAssertEqual(vm.transactions.count, 1)

        vm.delete(vm.transactions.first!)
        XCTAssertEqual(vm.transactions.count, 0)
    }

    // MARK: - TransactionViewModel – Search & Filter

    func test_search_by_note_returns_matching_transactions() {
        let vm  = TransactionViewModel()
        let cat = firstCategory()!
        vm.addTransaction(amount: 10, type: .expense, category: cat,
                          note: "Coffee shop", date: Date(), paymentType: nil,
                          latitude: nil, longitude: nil, locationName: nil, receiptData: nil)
        vm.addTransaction(amount: 20, type: .expense, category: cat,
                          note: "Grocery store", date: Date(), paymentType: nil,
                          latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        vm.searchText = "coffee"
        let groups = vm.grouped
        let items  = groups.flatMap(\.items)
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.note, "Coffee shop")
    }

    func test_search_case_insensitive() {
        let vm  = TransactionViewModel()
        let cat = firstCategory()!
        vm.addTransaction(amount: 15, type: .expense, category: cat,
                          note: "UBER EATS", date: Date(), paymentType: nil,
                          latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        vm.searchText = "uber"
        XCTAssertFalse(vm.grouped.flatMap(\.items).isEmpty)
    }

    func test_category_filter_returns_only_matching_category() {
        let vm   = TransactionViewModel()
        let cats = allCategories()
        XCTAssertGreaterThanOrEqual(cats.count, 2)
        let cat1 = cats[0], cat2 = cats[1]

        vm.addTransaction(amount: 10, type: .expense, category: cat1,
                          note: "cat1 txn", date: Date(), paymentType: nil,
                          latitude: nil, longitude: nil, locationName: nil, receiptData: nil)
        vm.addTransaction(amount: 20, type: .expense, category: cat2,
                          note: "cat2 txn", date: Date(), paymentType: nil,
                          latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        vm.selectedCategoryFilter = cat1.id
        let items = vm.grouped.flatMap(\.items)
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.category?.id, cat1.id)
    }

    func test_empty_search_returns_all_transactions() {
        let vm  = TransactionViewModel()
        let cat = firstCategory()!
        vm.addTransaction(amount: 1, type: .expense, category: cat,
                          note: "A", date: Date(), paymentType: nil,
                          latitude: nil, longitude: nil, locationName: nil, receiptData: nil)
        vm.addTransaction(amount: 2, type: .expense, category: cat,
                          note: "B", date: Date(), paymentType: nil,
                          latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        vm.searchText = ""
        XCTAssertEqual(vm.grouped.flatMap(\.items).count, 2)
    }

    // MARK: - TransactionViewModel – Date grouping

    func test_grouped_today_label_for_todays_transactions() {
        let vm  = TransactionViewModel()
        vm.addTransaction(amount: 10, type: .expense, category: firstCategory()!,
                          note: "Today txn", date: Date(), paymentType: nil,
                          latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        let labels = vm.grouped.map(\.label)
        XCTAssertTrue(labels.contains("Today"))
    }

    func test_grouped_yesterday_label_for_yesterday() {
        let vm        = TransactionViewModel()
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        vm.addTransaction(amount: 5, type: .expense, category: firstCategory()!,
                          note: "Yesterday txn", date: yesterday, paymentType: nil,
                          latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        let labels = vm.grouped.map(\.label)
        XCTAssertTrue(labels.contains("Yesterday"), "Should label yesterday's transaction as 'Yesterday'")
    }

    func test_grouped_older_transaction_uses_date_header() {
        let vm      = TransactionViewModel()
        let lastWk  = Calendar.current.date(byAdding: .day, value: -8, to: Date())!
        vm.addTransaction(amount: 30, type: .expense, category: firstCategory()!,
                          note: "Old txn", date: lastWk, paymentType: nil,
                          latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        let labels = vm.grouped.map(\.label)
        XCTAssertFalse(labels.contains("Today"), "Old txn should not be labelled Today")
        XCTAssertFalse(labels.contains("Yesterday"), "Old txn should not be labelled Yesterday")
        XCTAssertFalse(labels.isEmpty, "Must have at least one group header")
    }

    func test_grouped_cross_year_transactions_get_separate_headers() {
        let vm  = TransactionViewModel()
        let cat = firstCategory()!

        var comps2024 = DateComponents(); comps2024.year = 2024; comps2024.month = 5; comps2024.day = 7
        var comps2025 = DateComponents(); comps2025.year = 2025; comps2025.month = 5; comps2025.day = 7
        let date2024 = Calendar.current.date(from: comps2024)!
        let date2025 = Calendar.current.date(from: comps2025)!

        vm.addTransaction(amount: 10, type: .expense, category: cat, note: "2024", date: date2024,
                          paymentType: nil, latitude: nil, longitude: nil, locationName: nil, receiptData: nil)
        vm.addTransaction(amount: 10, type: .expense, category: cat, note: "2025", date: date2025,
                          paymentType: nil, latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        let labels = vm.grouped.map(\.label)
        XCTAssertEqual(Set(labels).count, labels.count, "Cross-year same M/D should produce distinct headers")
    }

    // MARK: - CategoryViewModel – CRUD

    func test_addCategory_creates_custom_category() {
        let vm = CategoryViewModel()
        let before = vm.categories.count
        vm.addCategory(name: "Gym", iconName: "dumbbell", colorHex: "#FF5733")
        XCTAssertEqual(vm.categories.count, before + 1)
        XCTAssertTrue(vm.categories.contains { $0.name == "Gym" })
    }

    func test_addCategory_marks_as_not_default() {
        let vm = CategoryViewModel()
        vm.addCategory(name: "Gym", iconName: "dumbbell", colorHex: "#FF5733")
        let cat = vm.categories.first { $0.name == "Gym" }!
        XCTAssertFalse(cat.isDefault)
    }

    func test_updateCategory_changes_name() {
        let vm  = CategoryViewModel()
        let cat = vm.categories.first { !$0.isDefault } ?? {
            vm.addCategory(name: "Old", iconName: "tag", colorHex: "#000")
            return vm.categories.first { $0.name == "Old" }!
        }()
        vm.updateCategory(cat, name: "New Name", iconName: cat.iconName ?? "tag", colorHex: cat.colorHex ?? "#000")
        XCTAssertTrue(vm.categories.contains { $0.name == "New Name" })
    }

    func test_deleteCategory_removes_it() {
        let vm = CategoryViewModel()
        vm.addCategory(name: "DeleteMe", iconName: "trash", colorHex: "#999")
        let cat = vm.categories.first { $0.name == "DeleteMe" }!
        vm.delete(cat)
        XCTAssertFalse(vm.categories.contains { $0.name == "DeleteMe" })
    }

    func test_setBudget_creates_budget() {
        let vm  = CategoryViewModel()
        let cat = vm.categories.first { $0.isDefault }!
        vm.setBudget(for: cat, monthlyLimit: 300)
        XCTAssertNotNil(cat.budget)
        XCTAssertEqual(cat.budget?.monthlyLimit, 300, accuracy: 0.001)
    }

    func test_setBudget_updates_existing() {
        let vm  = CategoryViewModel()
        let cat = vm.categories.first { $0.isDefault }!
        vm.setBudget(for: cat, monthlyLimit: 100)
        vm.setBudget(for: cat, monthlyLimit: 250)
        XCTAssertEqual(cat.budget?.monthlyLimit, 250, accuracy: 0.001)
    }

    func test_removeBudget_clears_budget() {
        let vm  = CategoryViewModel()
        let cat = vm.categories.first { $0.isDefault }!
        vm.setBudget(for: cat, monthlyLimit: 100)
        XCTAssertNotNil(cat.budget)
        vm.removeBudget(from: cat)
        XCTAssertNil(cat.budget)
    }

    func test_monthlySpent_returns_zero_when_no_transactions() {
        let vm  = CategoryViewModel()
        let cat = vm.categories.first { $0.isDefault }!
        XCTAssertEqual(vm.monthlySpent(for: cat), 0, accuracy: 0.001)
    }

    func test_monthlySpent_sums_only_expenses_for_current_month() {
        let vm  = CategoryViewModel()
        let txVM = TransactionViewModel()
        let cat = vm.categories.first { $0.isDefault }!

        txVM.addTransaction(amount: 50, type: .expense, category: cat, note: nil,
                            date: Date(), paymentType: nil,
                            latitude: nil, longitude: nil, locationName: nil, receiptData: nil)
        txVM.addTransaction(amount: 30, type: .income, category: cat, note: nil,
                            date: Date(), paymentType: nil,
                            latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        let spent = vm.monthlySpent(for: cat)
        XCTAssertEqual(spent, 50, accuracy: 0.001, "Income should not count towards monthly spend")
    }

    // MARK: - DashboardViewModel – balance calculation

    func test_dashboard_totalBalance_income_minus_expense() {
        let cat  = firstCategory()!
        let txVM = TransactionViewModel()
        txVM.addTransaction(amount: 1000, type: .income, category: cat, note: nil,
                            date: Date(), paymentType: nil,
                            latitude: nil, longitude: nil, locationName: nil, receiptData: nil)
        txVM.addTransaction(amount: 350, type: .expense, category: cat, note: nil,
                            date: Date(), paymentType: nil,
                            latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        let dash = DashboardViewModel()
        dash.refresh()
        XCTAssertEqual(dash.totalBalance,    650,  accuracy: 0.01)
        XCTAssertEqual(dash.monthlyIncome,   1000, accuracy: 0.01)
        XCTAssertEqual(dash.monthlyExpense,  350,  accuracy: 0.01)
    }

    func test_dashboard_recentTransactions_returns_max_5() {
        let cat  = firstCategory()!
        let txVM = TransactionViewModel()
        for i in 0..<8 {
            txVM.addTransaction(amount: Double(i + 1), type: .expense, category: cat,
                                note: "txn\(i)", date: Date(), paymentType: nil,
                                latitude: nil, longitude: nil, locationName: nil, receiptData: nil)
        }

        let dash = DashboardViewModel()
        dash.refresh()
        XCTAssertLessThanOrEqual(dash.recentTransactions.count, 5, "Dashboard should show at most 5 recent transactions")
    }

    func test_dashboard_overBudgetCategories_detected() {
        let catVM = CategoryViewModel()
        let cat   = catVM.categories.first { $0.isDefault }!
        catVM.setBudget(for: cat, monthlyLimit: 10)

        let txVM = TransactionViewModel()
        txVM.addTransaction(amount: 50, type: .expense, category: cat, note: nil,
                            date: Date(), paymentType: nil,
                            latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        let dash = DashboardViewModel()
        dash.refresh()
        XCTAssertTrue(dash.overBudgetCategories.contains(cat.name ?? ""), "Should flag the over-budget category")
    }

    // MARK: - ReportsViewModel

    func test_reportsVM_totalSpent_matches_expense_transactions() {
        let cat  = firstCategory()!
        let txVM = TransactionViewModel()
        txVM.addTransaction(amount: 75, type: .expense, category: cat, note: nil,
                            date: Date(), paymentType: nil,
                            latitude: nil, longitude: nil, locationName: nil, receiptData: nil)
        txVM.addTransaction(amount: 25, type: .income, category: cat, note: nil,
                            date: Date(), paymentType: nil,
                            latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        let vm = ReportsViewModel()
        vm.selectedPeriod = .monthly
        vm.refresh()
        XCTAssertEqual(vm.totalSpent,  75, accuracy: 0.01, "Income must not inflate totalSpent")
        XCTAssertEqual(vm.totalIncome, 25, accuracy: 0.01)
    }

    func test_reportsVM_categoryBreakdown_sums_correctly() {
        let cats = allCategories()
        XCTAssertGreaterThanOrEqual(cats.count, 2)
        let cat1 = cats[0], cat2 = cats[1]

        let txVM = TransactionViewModel()
        txVM.addTransaction(amount: 60, type: .expense, category: cat1, note: nil,
                            date: Date(), paymentType: nil,
                            latitude: nil, longitude: nil, locationName: nil, receiptData: nil)
        txVM.addTransaction(amount: 40, type: .expense, category: cat2, note: nil,
                            date: Date(), paymentType: nil,
                            latitude: nil, longitude: nil, locationName: nil, receiptData: nil)

        let vm = ReportsViewModel()
        vm.selectedPeriod = .monthly
        vm.refresh()

        let total = vm.categoryBreakdown.reduce(0) { $0 + $1.amount }
        XCTAssertEqual(total, 100, accuracy: 0.01)

        let percents = vm.categoryBreakdown.reduce(0) { $0 + $1.percent }
        XCTAssertEqual(percents, 100, accuracy: 0.5, "All category percents should sum to ~100%")
    }

    func test_reportsVM_prevMonth_shifts_range_back() {
        let vm = ReportsViewModel()
        let initial = vm.selectedMonth
        vm.prevMonth()
        XCTAssertLessThan(vm.selectedMonth, initial)
    }

    func test_reportsVM_nextMonth_shifts_range_forward() {
        let vm = ReportsViewModel()
        let initial = vm.selectedMonth
        vm.nextMonth()
        XCTAssertGreaterThan(vm.selectedMonth, initial)
    }

    // MARK: - SettingsViewModel

    func test_settingsVM_save_persists_values() {
        let vm = SettingsViewModel()
        vm.fullName             = "Jane Doe"
        vm.selectedCurrencyCode = "EUR"
        vm.monthlyIncome        = 3500
        vm.biometricEnabled     = false
        vm.save()

        let vm2 = SettingsViewModel()
        XCTAssertEqual(vm2.fullName,             "Jane Doe")
        XCTAssertEqual(vm2.selectedCurrencyCode, "EUR")
        XCTAssertEqual(vm2.monthlyIncome,         3500, accuracy: 0.01)
        XCTAssertFalse(vm2.biometricEnabled)
    }

    func test_settingsVM_load_reflects_stored_settings() {
        let settings = stack.fetchUserSettings()
        settings.fullName             = "Bob"
        settings.selectedCurrencyCode = "JPY"
        stack.save()

        let vm = SettingsViewModel()
        XCTAssertEqual(vm.fullName,             "Bob")
        XCTAssertEqual(vm.selectedCurrencyCode, "JPY")
    }

    // MARK: - Helpers

    private func firstCategory() -> SSCategory? {
        let req = NSFetchRequest<SSCategory>(entityName: "Category")
        req.fetchLimit = 1
        return try? ctx.fetch(req).first
    }

    private func allCategories() -> [SSCategory] {
        let req = NSFetchRequest<SSCategory>(entityName: "Category")
        return (try? ctx.fetch(req)) ?? []
    }
}
