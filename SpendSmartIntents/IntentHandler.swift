import Intents
import CoreData

// Add this target in Xcode: File > New > Target > Intents Extension
// Set the bundle ID to: com.tharani.Spend-Smart.Intents
// Add AppGroupConstants.swift and CoreDataStack.swift to this target's membership

final class IntentHandler: INExtension {
    override func handler(for intent: INIntent) -> Any {
        if intent is LogExpenseIntent { return LogExpenseIntentHandler() }
        return self
    }
}

final class LogExpenseIntentHandler: NSObject, LogExpenseIntentHandling {

    func handle(intent: LogExpenseIntent, completion: @escaping (LogExpenseIntentResponse) -> Void) {
        let amount   = intent.amount?.doubleValue ?? 0
        let catName  = intent.categoryName ?? "Other"
        let note     = intent.note

        guard amount > 0 else {
            completion(LogExpenseIntentResponse(code: .failure, userActivity: nil))
            return
        }

        let container = NSPersistentContainer(name: "Spend_Smart")
        if let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: AppGroupConstants.suiteName
        ) {
            let storeURL = groupURL.appendingPathComponent("SpendSmart.sqlite")
            let desc = NSPersistentStoreDescription(url: storeURL)
            container.persistentStoreDescriptions = [desc]
        }
        container.loadPersistentStores { _, error in
            guard error == nil else {
                completion(LogExpenseIntentResponse(code: .failure, userActivity: nil))
                return
            }
            let ctx = container.viewContext
            let catReq = NSFetchRequest<Category>(entityName: "Category")
            catReq.predicate = NSPredicate(format: "name ==[c] %@", catName)
            let category = (try? ctx.fetch(catReq))?.first

            let txn = Transaction(context: ctx)
            txn.id       = UUID()
            txn.amount   = amount
            txn.type     = "expense"
            txn.note     = note
            txn.date     = Date()
            txn.category = category

            do {
                try ctx.save()
                completion(LogExpenseIntentResponse(code: .success, userActivity: nil))
            } catch {
                completion(LogExpenseIntentResponse(code: .failure, userActivity: nil))
            }
        }
    }

    func confirm(intent: LogExpenseIntent, completion: @escaping (LogExpenseIntentResponse) -> Void) {
        completion(LogExpenseIntentResponse(code: .ready, userActivity: nil))
    }

    func resolveAmount(for intent: LogExpenseIntent, with completion: @escaping (LogExpenseAmountResolutionResult) -> Void) {
        guard let amount = intent.amount, amount.doubleValue > 0 else {
            completion(LogExpenseAmountResolutionResult.needsValue())
            return
        }
        completion(LogExpenseAmountResolutionResult.success(with: amount.doubleValue))
    }
}
