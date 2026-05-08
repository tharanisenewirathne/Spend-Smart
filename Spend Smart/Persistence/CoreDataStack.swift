import CoreData
import WidgetKit

final class CoreDataStack {
    static let shared = CoreDataStack()

    let container: NSPersistentContainer

    var viewContext: NSManagedObjectContext { container.viewContext }

    private init() {
        container = NSPersistentContainer(name: "Spend_Smart")

        if let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: AppGroupConstants.suiteName
        ) {
            let storeURL = groupURL.appendingPathComponent("SpendSmart.sqlite")
            let desc = NSPersistentStoreDescription(url: storeURL)
            desc.shouldMigrateStoreAutomatically = true
            desc.shouldInferMappingModelAutomatically = true
            container.persistentStoreDescriptions = [desc]
        }

        container.loadPersistentStores { _, error in
            if let error {
                fatalError("CoreData load failed: \(error)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    func save() {
        let ctx = container.viewContext
        guard ctx.hasChanges else { return }
        do {
            try ctx.save()
            syncSharedDefaults()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("[CoreData] save error: \(error)")
        }
    }

    func newBackgroundContext() -> NSManagedObjectContext {
        let ctx = container.newBackgroundContext()
        ctx.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        return ctx
    }

    func deleteAllData() {
        let ctx = container.viewContext
        for entity in container.managedObjectModel.entities {
            guard let name = entity.name else { continue }
            let req = NSFetchRequest<NSFetchRequestResult>(entityName: name)
            let del = NSBatchDeleteRequest(fetchRequest: req)
            del.resultType = .resultTypeObjectIDs
            if let result = try? ctx.execute(del) as? NSBatchDeleteResult,
               let ids = result.result as? [NSManagedObjectID] {
                NSManagedObjectContext.mergeChanges(
                    fromRemoteContextSave: [NSDeletedObjectsKey: ids],
                    into: [ctx]
                )
            }
        }
        save()
    }

    func fetchUserSettings() -> UserSettings {
        let req = NSFetchRequest<UserSettings>(entityName: "UserSettings")
        req.fetchLimit = 1
        if let existing = try? viewContext.fetch(req).first {
            return existing
        }
        let settings = UserSettings(context: viewContext)
        settings.id = UUID()
        settings.selectedCurrencyCode = "USD"
        settings.biometricLockEnabled = true
        settings.lockOnBackground = true
        settings.notifyBudgetAlert = true
        settings.notifyOverspend = true
        settings.notifyWeeklySummary = true
        settings.notifyBillReminder = true
        settings.notifyMonthlyReport = true
        settings.hasCompletedOnboarding = false
        save()
        return settings
    }

    private func syncSharedDefaults() {
        let ctx = container.viewContext
        let cal = Calendar.current
        let now = Date()
        let startOfDay = cal.startOfDay(for: now)
        let startOfMonth = cal.date(from: cal.dateComponents([.year, .month], from: now))!

        let todayReq = NSFetchRequest<Transaction>(entityName: "Transaction")
        todayReq.predicate = NSPredicate(
            format: "date >= %@ AND type == %@", startOfDay as NSDate, "expense"
        )
        let todaySpend = (try? ctx.fetch(todayReq))?.reduce(0.0) { $0 + $1.amount } ?? 0

        let monthExpReq = NSFetchRequest<Transaction>(entityName: "Transaction")
        monthExpReq.predicate = NSPredicate(
            format: "date >= %@ AND type == %@", startOfMonth as NSDate, "expense"
        )
        let monthlySpend = (try? ctx.fetch(monthExpReq))?.reduce(0.0) { $0 + $1.amount } ?? 0

        let monthIncReq = NSFetchRequest<Transaction>(entityName: "Transaction")
        monthIncReq.predicate = NSPredicate(
            format: "date >= %@ AND type == %@", startOfMonth as NSDate, "income"
        )
        let monthlyIncome = (try? ctx.fetch(monthIncReq))?.reduce(0.0) { $0 + $1.amount } ?? 0

        let budgetReq = NSFetchRequest<Budget>(entityName: "Budget")
        budgetReq.predicate = NSPredicate(format: "month == %@", startOfMonth as NSDate)
        let budgetTotal = (try? ctx.fetch(budgetReq))?.reduce(0.0) { $0 + $1.monthlyLimit } ?? 0

        let currencyCode = fetchUserSettings().selectedCurrencyCode ?? "USD"

        let defaults = AppGroupConstants.sharedDefaults
        defaults.set(todaySpend,    forKey: AppGroupConstants.Keys.todaySpending)
        defaults.set(monthlySpend,  forKey: AppGroupConstants.Keys.monthlySpendingTotal)
        defaults.set(monthlyIncome, forKey: AppGroupConstants.Keys.monthlyIncomeTotal)
        defaults.set(budgetTotal,   forKey: AppGroupConstants.Keys.monthlyBudgetTotal)
        defaults.set(currencyCode,  forKey: AppGroupConstants.Keys.selectedCurrency)
        defaults.set(now,           forKey: AppGroupConstants.Keys.lastUpdated)
    }

    // Drains any transactions queued by the Siri / AppIntents LogExpenseIntent
    // and persists them into Core Data. Called on foreground in SpendSmartApp.
    func processPendingSiriTransactions() {
        let defaults = AppGroupConstants.sharedDefaults
        guard let pending = defaults.array(forKey: "pendingSiriTransactions") as? [[String: Any]],
              !pending.isEmpty else { return }

        defaults.removeObject(forKey: "pendingSiriTransactions")

        let ctx = container.viewContext
        let catReq = NSFetchRequest<Category>(entityName: "Category")
        let allCategories = (try? ctx.fetch(catReq)) ?? []

        for item in pending {
            guard let amount = item["amount"] as? Double,
                  let timestamp = item["date"] as? Double else { continue }
            let categoryName = item["categoryName"] as? String ?? "Other"
            let note = item["note"] as? String ?? ""
            let type = item["type"] as? String ?? "expense"

            let tx = Transaction(context: ctx)
            tx.id = UUID()
            tx.amount = amount
            tx.type = type
            tx.note = note.isEmpty ? nil : note
            tx.date = Date(timeIntervalSince1970: timestamp)
            tx.paymentType = "Other"
            tx.category = allCategories.first { $0.name == categoryName }
                ?? allCategories.first { $0.name == "Other" }
        }
        save()
    }

    func seedDefaultCategories() {
        let req = NSFetchRequest<Category>(entityName: "Category")
        req.predicate = NSPredicate(format: "isDefault == YES")
        let existing = (try? viewContext.fetch(req)) ?? []
        guard existing.isEmpty else { return }

        let defaults: [(name: String, icon: String, hex: String)] = [
            ("Food",          "fork.knife",           "#FF6B35"),
            ("Transport",     "car.fill",              "#4ECDC4"),
            ("Bills",         "house.fill",            "#45B7D1"),
            ("Entertainment", "tv.fill",               "#96CEB4"),
            ("Shopping",      "bag.fill",              "#FFEAA7"),
            ("Health",        "heart.fill",            "#DDA0DD"),
            ("Education",     "book.fill",             "#98D8C8"),
            ("Other",         "ellipsis.circle.fill",  "#B0C4DE"),
        ]

        for item in defaults {
            let cat = Category(context: viewContext)
            cat.id = UUID()
            cat.name = item.name
            cat.iconName = item.icon
            cat.colorHex = item.hex
            cat.isDefault = true
        }
        save()
    }
}
