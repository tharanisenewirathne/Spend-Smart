import SwiftUI
import CoreData

@Observable
final class SettingsViewModel {
    private let stack = CoreDataStack.shared

    var fullName:             String = ""
    var email:                String = ""
    var avatarData:           Data?
    var selectedCurrencyCode: String = "USD"
    var monthlyIncome:        Double = 0
    var biometricEnabled:     Bool   = true
    var lockOnBackground:     Bool   = true
    var notifyBudgetAlert:    Bool   = true
    var notifyOverspend:      Bool   = true
    var notifyWeeklySummary:  Bool   = true
    var notifyBillReminder:   Bool   = true
    var notifyMonthlyReport:  Bool   = true

    init() { load() }

    func load() {
        let s = stack.fetchUserSettings()
        fullName             = s.fullName ?? ""
        email                = s.email    ?? AuthService.shared.currentUserEmail ?? ""
        avatarData           = s.avatarData
        selectedCurrencyCode = s.selectedCurrencyCode ?? "USD"
        monthlyIncome        = s.monthlyIncome
        biometricEnabled     = s.biometricLockEnabled
        lockOnBackground     = s.lockOnBackground
        notifyBudgetAlert    = s.notifyBudgetAlert
        notifyOverspend      = s.notifyOverspend
        notifyWeeklySummary  = s.notifyWeeklySummary
        notifyBillReminder   = s.notifyBillReminder
        notifyMonthlyReport  = s.notifyMonthlyReport
    }

    func save() {
        let s = stack.fetchUserSettings()
        s.fullName             = fullName
        s.email                = email
        s.avatarData           = avatarData
        s.selectedCurrencyCode = selectedCurrencyCode
        s.monthlyIncome        = monthlyIncome
        s.biometricLockEnabled = biometricEnabled
        s.lockOnBackground     = lockOnBackground
        s.notifyBudgetAlert    = notifyBudgetAlert
        s.notifyOverspend      = notifyOverspend
        s.notifyWeeklySummary  = notifyWeeklySummary
        s.notifyBillReminder   = notifyBillReminder
        s.notifyMonthlyReport  = notifyMonthlyReport
        CurrencyService.shared.selectedCurrencyCode = selectedCurrencyCode
        stack.save()
        Task { await NotificationService.shared.rescheduleRecurring() }
    }

    func signOut() {
        AuthService.shared.signOut()
    }
}
