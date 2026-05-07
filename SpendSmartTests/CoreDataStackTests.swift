import XCTest
import CoreData
@testable import Spend_Smart


final class CoreDataStackTests: XCTestCase {

    private var stack: CoreDataStack { CoreDataStack.shared }
    private var ctx: NSManagedObjectContext { stack.viewContext }

    override func setUp() {
        super.setUp()
        stack.deleteAllData()
    }

    override func tearDown() {
        super.tearDown()
        stack.deleteAllData()
    }

    // MARK: - Default category seeding

    func test_seedDefaultCategories_creates_8_categories() {
        stack.seedDefaultCategories()
        let req = NSFetchRequest<SSCategory>(entityName: "Category")
        let cats = (try? ctx.fetch(req)) ?? []
        XCTAssertEqual(cats.count, 8)
    }

    func test_seedDefaultCategories_all_marked_isDefault() {
        stack.seedDefaultCategories()
        let req = NSFetchRequest<SSCategory>(entityName: "Category")
        req.predicate = NSPredicate(format: "isDefault == YES")
        let defaultCats = (try? ctx.fetch(req)) ?? []
        XCTAssertEqual(defaultCats.count, 8)
    }

    func test_seedDefaultCategories_is_idempotent() {
        stack.seedDefaultCategories()
        stack.seedDefaultCategories()
        let req = NSFetchRequest<SSCategory>(entityName: "Category")
        let cats = (try? ctx.fetch(req)) ?? []
        XCTAssertEqual(cats.count, 8, "Seeding twice must not duplicate categories")
    }

    func test_seedDefaultCategories_expected_names() {
        stack.seedDefaultCategories()
        let req = NSFetchRequest<SSCategory>(entityName: "Category")
        let names = Set((try? ctx.fetch(req))?.compactMap(\.name) ?? [])
        let expected: Set<String> = ["Food","Transport","Bills","Entertainment","Shopping","Health","Education","Other"]
        XCTAssertEqual(names, expected)
    }

    func test_seedDefaultCategories_categories_have_valid_icons() {
        stack.seedDefaultCategories()
        let req = NSFetchRequest<SSCategory>(entityName: "Category")
        let cats = (try? ctx.fetch(req)) ?? []
        for cat in cats {
            XCTAssertFalse((cat.iconName ?? "").isEmpty, "\(cat.name ?? "?") should have an icon")
        }
    }

    // MARK: - UserSettings

    func test_fetchUserSettings_returns_defaults_on_first_call() {
        let settings = stack.fetchUserSettings()
        XCTAssertEqual(settings.selectedCurrencyCode, "USD")
        XCTAssertTrue(settings.biometricLockEnabled)
        XCTAssertTrue(settings.lockOnBackground)
        XCTAssertTrue(settings.notifyBudgetAlert)
        XCTAssertTrue(settings.notifyOverspend)
        XCTAssertFalse(settings.hasCompletedOnboarding)
    }

    func test_fetchUserSettings_is_idempotent() {
        let s1 = stack.fetchUserSettings()
        let s2 = stack.fetchUserSettings()
        XCTAssertEqual(s1.objectID, s2.objectID, "Must return the same UserSettings object")
    }

    func test_fetchUserSettings_persists_changes() {
        let s = stack.fetchUserSettings()
        s.fullName = "Alice"
        s.selectedCurrencyCode = "GBP"
        stack.save()

        let reloaded = stack.fetchUserSettings()
        XCTAssertEqual(reloaded.fullName, "Alice")
        XCTAssertEqual(reloaded.selectedCurrencyCode, "GBP")
    }

    // MARK: - Transaction CRUD

    func test_save_and_fetch_transaction() {
        stack.seedDefaultCategories()
        let cat = fetchFirstCategory()!

        let txn = Transaction(context: ctx)
        txn.id = UUID()
        txn.amount = 42.99
        txn.type = "expense"
        txn.date = Date()
        txn.category = cat
        stack.save()

        let req = NSFetchRequest<Transaction>(entityName: "Transaction")
        let fetched = (try? ctx.fetch(req)) ?? []
        XCTAssertEqual(fetched.count, 1)
        XCTAssertEqual(fetched.first!.amount, 42.99, accuracy: 0.001)
        XCTAssertEqual(fetched.first?.type, "expense")
    }

    func test_delete_transaction() {
        stack.seedDefaultCategories()
        let cat = fetchFirstCategory()!

        let txn = Transaction(context: ctx)
        txn.id = UUID()
        txn.amount = 10
        txn.type = "income"
        txn.date = Date()
        txn.category = cat
        stack.save()

        ctx.delete(txn)
        stack.save()

        let req = NSFetchRequest<Transaction>(entityName: "Transaction")
        XCTAssertEqual((try? ctx.fetch(req))?.count, 0)
    }

    func test_update_transaction_amount() {
        stack.seedDefaultCategories()
        let cat = fetchFirstCategory()!

        let txn = Transaction(context: ctx)
        txn.id = UUID()
        txn.amount = 20
        txn.type = "expense"
        txn.date = Date()
        txn.category = cat
        stack.save()

        txn.amount = 99.50
        stack.save()

        let req = NSFetchRequest<Transaction>(entityName: "Transaction")
        XCTAssertEqual((try? ctx.fetch(req))?.first!.amount, 99.50, accuracy: 0.001)
    }

    // MARK: - Category & Budget CRUD

    func test_custom_category_creation() {
        let cat = SSCategory(context: ctx)
        cat.id = UUID()
        cat.name = "Gym"
        cat.iconName = "dumbbell"
        cat.colorHex = "#FF0000"
        cat.isDefault = false
        stack.save()

        let req = NSFetchRequest<SSCategory>(entityName: "Category")
        req.predicate = NSPredicate(format: "name == %@", "Gym")
        let results = (try? ctx.fetch(req)) ?? []
        XCTAssertEqual(results.count, 1)
        XCTAssertFalse(results.first!.isDefault)
    }

    func test_budget_creation_and_relationship() {
        stack.seedDefaultCategories()
        let cat = fetchFirstCategory()!

        let budget = Budget(context: ctx)
        budget.id = UUID()
        budget.monthlyLimit = 500
        budget.month = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: Date()))!
        budget.category = cat
        stack.save()

        let req = NSFetchRequest<Budget>(entityName: "Budget")
        let budgets = (try? ctx.fetch(req)) ?? []
        XCTAssertEqual(budgets.count, 1)
        XCTAssertEqual(budgets.first!.monthlyLimit, 500, accuracy: 0.001)
        XCTAssertEqual(budgets.first?.category?.objectID, cat.objectID)
    }

    func test_delete_category_cascades_budget() {
        stack.seedDefaultCategories()
        let cat = fetchFirstCategory()!

        let budget = Budget(context: ctx)
        budget.id = UUID()
        budget.monthlyLimit = 100
        budget.month = Date()
        budget.category = cat
        stack.save()

        ctx.delete(cat)
        stack.save()

        let req = NSFetchRequest<Budget>(entityName: "Budget")
        XCTAssertEqual((try? ctx.fetch(req))?.count, 0, "Budget should cascade-delete with its category")
    }

    // MARK: - deleteAllData

    func test_deleteAllData_removes_all_entities() {
        stack.seedDefaultCategories()
        let cat = fetchFirstCategory()!
        let txn = Transaction(context: ctx)
        txn.id = UUID(); txn.amount = 5; txn.type = "expense"; txn.date = Date(); txn.category = cat
        stack.save()

        stack.deleteAllData()

        let txnReq = NSFetchRequest<Transaction>(entityName: "Transaction")
        let catReq = NSFetchRequest<SSCategory>(entityName: "Category")
        XCTAssertEqual((try? ctx.fetch(txnReq))?.count, 0)
        XCTAssertEqual((try? ctx.fetch(catReq))?.count, 0)
    }

    // MARK: - Helpers

    private func fetchFirstCategory() -> SSCategory? {
        let req = NSFetchRequest<SSCategory>(entityName: "Category")
        req.fetchLimit = 1
        return try? ctx.fetch(req).first
    }
}
