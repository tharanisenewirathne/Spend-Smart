import SwiftUI
import CoreData

@Observable
final class CategoryViewModel {
    private let stack   = CoreDataStack.shared
    private let context: NSManagedObjectContext

    var categories: [Category] = []

    init() {
        context = CoreDataStack.shared.viewContext
        fetch()
    }

    func fetch() {
        let req = NSFetchRequest<Category>(entityName: "Category")
        req.sortDescriptors = [
            NSSortDescriptor(keyPath: \Category.isDefault, ascending: false),
            NSSortDescriptor(keyPath: \Category.name, ascending: true)
        ]
        categories = (try? context.fetch(req)) ?? []
    }

    func addCategory(name: String, iconName: String, colorHex: String) {
        let cat = Category(context: context)
        cat.id       = UUID()
        cat.name     = name
        cat.iconName = iconName
        cat.colorHex = colorHex
        cat.isDefault = false
        stack.save()
        fetch()
    }

    func updateCategory(_ cat: Category, name: String, iconName: String, colorHex: String) {
        cat.name     = name
        cat.iconName = iconName
        cat.colorHex = colorHex
        stack.save()
        fetch()
    }

    func delete(_ cat: Category) {
        context.delete(cat)
        stack.save()
        fetch()
    }

    func setBudget(for category: Category, monthlyLimit: Double) {
        let cal = Calendar.current
        let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!

        if let existing = category.budget {
            existing.monthlyLimit = monthlyLimit
            existing.month = monthStart
        } else {
            let budget = Budget(context: context)
            budget.id           = UUID()
            budget.monthlyLimit = monthlyLimit
            budget.month        = monthStart
            budget.category     = category
        }
        stack.save()
        fetch()
    }

    func removeBudget(from category: Category) {
        if let budget = category.budget {
            context.delete(budget)
        }
        stack.save()
        fetch()
    }

    func monthlySpent(for category: Category) -> Double {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        let req = NSFetchRequest<Transaction>(entityName: "Transaction")
        req.predicate = NSPredicate(
            format: "category == %@ AND date >= %@ AND type == %@",
            category, start as NSDate, "expense"
        )
        return (try? context.fetch(req))?.reduce(0) { $0 + $1.amount } ?? 0
    }
}
