import SwiftUI
import CoreData

@Observable
final class TransactionViewModel {
    private let stack   = CoreDataStack.shared
    private let context: NSManagedObjectContext

    var transactions: [Transaction] = []
    var searchText   = ""
    var selectedCategoryFilter: UUID? = nil
    var errorMessage: String?

    init() {
        context = CoreDataStack.shared.viewContext
        fetchAll()
    }

    var grouped: [(label: String, items: [Transaction])] {
        let filtered = filterTransactions()
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let yesterday = cal.date(byAdding: .day, value: -1, to: today)!

        var dict: [String: [Transaction]] = [:]
        let fmt = DateFormatter()
        fmt.dateFormat = "MMMM d, yyyy"

        for txn in filtered {
            let d = txn.date ?? Date()
            let key: String
            if cal.isDate(d, inSameDayAs: today)          { key = "Today" }
            else if cal.isDate(d, inSameDayAs: yesterday) { key = "Yesterday" }
            else { key = fmt.string(from: d) }
            dict[key, default: []].append(txn)
        }

        let order = ["Today", "Yesterday"] + dict.keys
            .filter { $0 != "Today" && $0 != "Yesterday" }
            .sorted { a, b in
                guard let ta = fmt.date(from: a), let tb = fmt.date(from: b) else { return false }
                return ta > tb
            }

        return order.compactMap { key in
            guard let items = dict[key], !items.isEmpty else { return nil }
            return (label: key, items: items.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) })
        }
    }

    func fetchAll() {
        let req = NSFetchRequest<Transaction>(entityName: "Transaction")
        req.sortDescriptors = [NSSortDescriptor(keyPath: \Transaction.date, ascending: false)]
        transactions = (try? context.fetch(req)) ?? []
    }

    private func filterTransactions() -> [Transaction] {
        var result = transactions
        if !searchText.isEmpty {
            let q = searchText.lowercased()
            result = result.filter {
                ($0.note?.lowercased().contains(q) ?? false) ||
                ($0.category?.name?.lowercased().contains(q) ?? false)
            }
        }
        if let catID = selectedCategoryFilter {
            result = result.filter { $0.category?.id == catID }
        }
        return result
    }

    func addTransaction(
        amount: Double,
        type: TransactionType,
        category: Category,
        note: String?,
        date: Date,
        paymentType: PaymentType?,
        latitude: Double?,
        longitude: Double?,
        locationName: String?,
        receiptData: Data?
    ) {
        let txn = Transaction(context: context)
        txn.id          = UUID()
        txn.amount      = amount
        txn.type        = type.rawValue
        txn.category    = category
        txn.note        = note?.isEmpty == true ? nil : note
        txn.date        = date
        txn.paymentType = paymentType?.rawValue
        txn.latitude    = latitude ?? 0
        txn.longitude   = longitude ?? 0
        txn.locationName = locationName
        txn.receiptImageData = receiptData
        stack.save()
        fetchAll()
        NotificationService.shared.checkBudgetThresholds(for: category)
    }

    func updateTransaction(
        _ txn: Transaction,
        amount: Double,
        type: TransactionType,
        category: Category,
        note: String?,
        date: Date,
        paymentType: PaymentType?
    ) {
        txn.amount      = amount
        txn.type        = type.rawValue
        txn.category    = category
        txn.note        = note?.isEmpty == true ? nil : note
        txn.date        = date
        txn.paymentType = paymentType?.rawValue
        stack.save()
        fetchAll()
    }

    func delete(_ txn: Transaction) {
        context.delete(txn)
        stack.save()
        fetchAll()
    }
}
