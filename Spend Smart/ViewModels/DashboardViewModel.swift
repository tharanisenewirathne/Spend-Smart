import SwiftUI
import CoreData

@Observable
final class DashboardViewModel {
    private let stack = CoreDataStack.shared
    private let context: NSManagedObjectContext

    var totalBalance:      Double = 0
    var monthlyIncome:     Double = 0
    var monthlyExpense:    Double = 0
    var recentTransactions: [Transaction] = []
    var budgetItems:       [BudgetDisplayItem] = []
    var overBudgetCategories: [String] = []
    var userName: String   = ""

    private var frc: NSFetchedResultsController<Transaction>?

    init() {
        context = CoreDataStack.shared.viewContext
        refresh()
    }

    func refresh() {
        userName = CoreDataStack.shared.fetchUserSettings().fullName ?? AuthService.shared.currentUserName ?? "there"
        fetchMonthlyTotals()
        fetchRecentTransactions()
        fetchBudgets()
    }

    private func fetchMonthlyTotals() {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        let req = NSFetchRequest<Transaction>(entityName: "Transaction")
        req.predicate = NSPredicate(format: "date >= %@", start as NSDate)
        let txns = (try? context.fetch(req)) ?? []
        monthlyExpense = txns.filter { $0.type == "expense" }.reduce(0) { $0 + $1.amount }
        monthlyIncome  = txns.filter { $0.type == "income"  }.reduce(0) { $0 + $1.amount }
        totalBalance   = monthlyIncome - monthlyExpense
    }

    private func fetchRecentTransactions() {
        let req = NSFetchRequest<Transaction>(entityName: "Transaction")
        req.sortDescriptors = [NSSortDescriptor(keyPath: \Transaction.date, ascending: false)]
        req.fetchLimit = 5
        recentTransactions = (try? context.fetch(req)) ?? []
    }

    private func fetchBudgets() {
        let cal = Calendar.current
        let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!

        let catReq = NSFetchRequest<Category>(entityName: "Category")
        let categories = (try? context.fetch(catReq)) ?? []

        var items: [BudgetDisplayItem] = []
        var over: [String] = []

        for cat in categories {
            guard let budget = cat.budget, budget.monthlyLimit > 0 else { continue }
            let txReq = NSFetchRequest<Transaction>(entityName: "Transaction")
            txReq.predicate = NSPredicate(
                format: "category == %@ AND date >= %@ AND type == %@",
                cat, monthStart as NSDate, "expense"
            )
            let spent = (try? context.fetch(txReq))?.reduce(0) { $0 + $1.amount } ?? 0
            let item = BudgetDisplayItem(
                id: budget.id ?? UUID(),
                categoryName: cat.name ?? "",
                categoryIcon: cat.iconName ?? "tag",
                categoryColorHex: cat.colorHex ?? "#4CAF50",
                monthlyLimit: budget.monthlyLimit,
                amountUsed: spent,
                month: monthStart
            )
            items.append(item)
            if item.isOverBudget { over.append(cat.name ?? "") }
        }

        budgetItems = items.sorted { $0.percentUsed > $1.percentUsed }
        overBudgetCategories = over
    }
}
