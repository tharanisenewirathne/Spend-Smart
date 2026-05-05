import SwiftUI
import CoreData

enum TimePeriod: String, CaseIterable, Identifiable {
    case weekly  = "Weekly"
    case monthly = "Monthly"
    case yearly  = "Yearly"
    var id: String { rawValue }
}

struct DailySpending: Identifiable {
    var id: Int { day }
    let day: Int
    let amount: Double
}

struct CategorySpending: Identifiable {
    let id: UUID
    let name: String
    let colorHex: String
    let amount: Double
    let percent: Double
}

struct TopSpendingDay: Identifiable {
    let id = UUID()
    let date: Date
    let amount: Double
}

@Observable
final class ReportsViewModel {
    private let context = CoreDataStack.shared.viewContext

    var selectedPeriod: TimePeriod = .monthly
    var selectedMonth: Date = {
        let cal = Calendar.current
        return cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
    }()

    var totalSpent:  Double = 0
    var totalIncome: Double = 0
    var dailySpending: [DailySpending] = []
    var categoryBreakdown: [CategorySpending] = []
    var topSpendingDays: [TopSpendingDay] = []

    func refresh() {
        fetchTotals()
        fetchDailySpending()
        fetchCategoryBreakdown()
        fetchTopDays()
    }

    func nextMonth() {
        selectedMonth = Calendar.current.date(byAdding: .month, value: 1, to: selectedMonth) ?? selectedMonth
        refresh()
    }
    func prevMonth() {
        selectedMonth = Calendar.current.date(byAdding: .month, value: -1, to: selectedMonth) ?? selectedMonth
        refresh()
    }

    private var dateRange: (start: Date, end: Date) {
        let cal = Calendar.current
        switch selectedPeriod {
        case .weekly:
            let start = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
            let end   = cal.date(byAdding: .day, value: 7, to: start)!
            return (start, end)
        case .monthly:
            let end = cal.date(byAdding: .month, value: 1, to: selectedMonth)!
            return (selectedMonth, end)
        case .yearly:
            let yearStart = cal.date(from: cal.dateComponents([.year], from: selectedMonth))!
            let yearEnd   = cal.date(byAdding: .year, value: 1, to: yearStart)!
            return (yearStart, yearEnd)
        }
    }

    private func fetchTotals() {
        let (start, end) = dateRange
        let req = NSFetchRequest<Transaction>(entityName: "Transaction")
        req.predicate = NSPredicate(format: "date >= %@ AND date < %@", start as NSDate, end as NSDate)
        let txns = (try? context.fetch(req)) ?? []
        totalSpent  = txns.filter { $0.type == "expense" }.reduce(0) { $0 + $1.amount }
        totalIncome = txns.filter { $0.type == "income"  }.reduce(0) { $0 + $1.amount }
    }

    private func fetchDailySpending() {
        let (start, end) = dateRange
        let req = NSFetchRequest<Transaction>(entityName: "Transaction")
        req.predicate = NSPredicate(
            format: "date >= %@ AND date < %@ AND type == %@",
            start as NSDate, end as NSDate, "expense"
        )
        let txns = (try? context.fetch(req)) ?? []
        let cal = Calendar.current
        var byDay: [Int: Double] = [:]
        for txn in txns {
            let day = cal.component(.day, from: txn.date ?? Date())
            byDay[day, default: 0] += txn.amount
        }
        let daysInMonth = cal.range(of: .day, in: .month, for: selectedMonth)?.count ?? 30
        dailySpending = (1...daysInMonth).map { DailySpending(day: $0, amount: byDay[$0] ?? 0) }
    }

    private func fetchCategoryBreakdown() {
        let (start, end) = dateRange
        let catReq = NSFetchRequest<Category>(entityName: "Category")
        let cats = (try? context.fetch(catReq)) ?? []
        var items: [CategorySpending] = []
        for cat in cats {
            let req = NSFetchRequest<Transaction>(entityName: "Transaction")
            req.predicate = NSPredicate(
                format: "category == %@ AND date >= %@ AND date < %@ AND type == %@",
                cat, start as NSDate, end as NSDate, "expense"
            )
            let amt = (try? context.fetch(req))?.reduce(0) { $0 + $1.amount } ?? 0
            guard amt > 0 else { continue }
            items.append(CategorySpending(
                id: cat.id ?? UUID(),
                name: cat.name ?? "",
                colorHex: cat.colorHex ?? "#4CAF50",
                amount: amt,
                percent: totalSpent > 0 ? (amt / totalSpent) * 100 : 0
            ))
        }
        categoryBreakdown = items.sorted { $0.amount > $1.amount }
    }

    private func fetchTopDays() {
        let (start, end) = dateRange
        let req = NSFetchRequest<Transaction>(entityName: "Transaction")
        req.predicate = NSPredicate(
            format: "date >= %@ AND date < %@ AND type == %@",
            start as NSDate, end as NSDate, "expense"
        )
        let txns = (try? context.fetch(req)) ?? []
        let cal = Calendar.current
        var byDay: [Date: Double] = [:]
        for txn in txns {
            let day = cal.startOfDay(for: txn.date ?? Date())
            byDay[day, default: 0] += txn.amount
        }
        topSpendingDays = byDay.map { TopSpendingDay(date: $0.key, amount: $0.value) }
            .sorted { $0.amount > $1.amount }
            .prefix(5)
            .map { $0 }
    }
}
