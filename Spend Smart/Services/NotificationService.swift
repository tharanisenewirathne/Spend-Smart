import UserNotifications
import CoreData

final class NotificationService {
    static let shared = NotificationService()
    private let center = UNUserNotificationCenter.current()
    private init() {}

    func requestPermission() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            return false
        }
    }

    func checkBudgetThresholds(for category: Category) {
        let settings = CoreDataStack.shared.fetchUserSettings()
        guard let budget = category.budget, budget.monthlyLimit > 0 else { return }

        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        let req = NSFetchRequest<Transaction>(entityName: "Transaction")
        req.predicate = NSPredicate(
            format: "category == %@ AND date >= %@ AND type == %@",
            category, start as NSDate, "expense"
        )
        let spent = (try? CoreDataStack.shared.viewContext.fetch(req))?.reduce(0) { $0 + $1.amount } ?? 0
        let pct = spent / budget.monthlyLimit
        let name = category.name ?? "Unknown"
        let currency = CurrencyService.shared

        if settings.notifyOverspend && pct >= 1.0 {
            scheduleInstant(
                id: "over_\(category.id?.uuidString ?? name)",
                title: "Over Budget: \(name)",
                body: "You've spent \(currency.format(amount: spent)) — \(currency.format(amount: spent - budget.monthlyLimit)) over your \(currency.format(amount: budget.monthlyLimit)) limit."
            )
        } else if settings.notifyBudgetAlert && pct >= 0.8 && pct < 1.0 {
            scheduleInstant(
                id: "warn_\(category.id?.uuidString ?? name)",
                title: "Budget Alert: \(name)",
                body: "You've used \(Int(pct * 100))% of your \(currency.format(amount: budget.monthlyLimit)) budget (\(currency.format(amount: spent)) spent)."
            )
        }
    }

    func rescheduleRecurring() async {
        let settings = CoreDataStack.shared.fetchUserSettings()
        let ids = ["weekly_summary", "monthly_report"]
        center.removePendingNotificationRequests(withIdentifiers: ids)

        if settings.notifyWeeklySummary { scheduleWeeklySummary() }
        if settings.notifyMonthlyReport { scheduleMonthlyReport() }
    }

    private func scheduleInstant(id: String, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body  = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let req = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(req)
    }

    private func scheduleWeeklySummary() {
        let content = UNMutableNotificationContent()
        content.title = "Weekly Spending Summary"
        content.body  = "See how you spent this week in SpendSmart."
        content.sound = .default
        var dc = DateComponents()
        dc.weekday = 1; dc.hour = 9; dc.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)
        let req = UNNotificationRequest(identifier: "weekly_summary", content: content, trigger: trigger)
        center.add(req)
    }

    private func scheduleMonthlyReport() {
        let content = UNMutableNotificationContent()
        content.title = "Monthly Report Ready"
        content.body  = "Your spending report for last month is ready. Tap to review."
        content.sound = .default
        var dc = DateComponents()
        dc.day = 1; dc.hour = 9; dc.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)
        let req = UNNotificationRequest(identifier: "monthly_report", content: content, trigger: trigger)
        center.add(req)
    }

    func scheduleBillReminder(transactionName: String, dueDate: Date) {
        let settings = CoreDataStack.shared.fetchUserSettings()
        guard settings.notifyBillReminder else { return }
        let reminderDate = Calendar.current.date(byAdding: .day, value: -3, to: dueDate) ?? dueDate
        guard reminderDate > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = "Upcoming Bill"
        content.body  = "\(transactionName) is due in 3 days."
        content.sound = .default
        let dc = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminderDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: dc, repeats: false)
        let req = UNNotificationRequest(identifier: "bill_\(transactionName)", content: content, trigger: trigger)
        center.add(req)
    }
}
