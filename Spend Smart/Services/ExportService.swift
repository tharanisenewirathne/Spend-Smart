import Foundation
import CoreData

final class ExportService {
    static let shared = ExportService()
    private init() {}

    func exportTransactions() async -> URL? {
        let context = CoreDataStack.shared.viewContext
        let req = NSFetchRequest<Transaction>(entityName: "Transaction")
        req.sortDescriptors = [NSSortDescriptor(keyPath: \Transaction.date, ascending: false)]
        guard let txns = try? context.fetch(req) else { return nil }

        var csv = "Date,Type,Category,Amount,Currency,Note,Payment Type,Location\n"
        let formatter = ISO8601DateFormatter()
        let currency = CurrencyService.shared.selectedCurrencyCode

        for txn in txns {
            let date     = formatter.string(from: txn.date ?? Date())
            let type     = txn.type ?? ""
            let category = txn.category?.name ?? ""
            let amount   = String(format: "%.2f", txn.amount)
            let note     = (txn.note ?? "").replacingOccurrences(of: ",", with: ";")
            let payment  = txn.paymentType ?? ""
            let location = (txn.locationName ?? "").replacingOccurrences(of: ",", with: ";")
            csv += "\(date),\(type),\(category),\(amount),\(currency),\(note),\(payment),\(location)\n"
        }

        let fileDateFmt = DateFormatter()
        fileDateFmt.dateFormat = "yyyyMMdd_HHmmss"
        let tmpURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("SpendSmart_\(fileDateFmt.string(from: Date())).csv")

        do {
            try csv.write(to: tmpURL, atomically: true, encoding: .utf8)
            return tmpURL
        } catch {
            print("[ExportService] write error: \(error)")
            return nil
        }
    }
}
