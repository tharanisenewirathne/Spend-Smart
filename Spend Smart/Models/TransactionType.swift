import SwiftUI

enum TransactionType: String, CaseIterable, Identifiable {
    case expense = "expense"
    case income  = "income"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .expense: "Expense"
        case .income:  "Income"
        }
    }

    var color: Color {
        switch self {
        case .expense: DesignSystem.Colors.expense
        case .income:  DesignSystem.Colors.income
        }
    }

    var sign: String {
        switch self {
        case .expense: "-"
        case .income:  "+"
        }
    }
}

enum PaymentType: String, CaseIterable, Identifiable {
    case cash     = "Cash"
    case card     = "Card"
    case transfer = "Transfer"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .cash:     "banknote"
        case .card:     "creditcard"
        case .transfer: "arrow.left.arrow.right"
        }
    }
}

enum AppError: LocalizedError {
    case saveFailure(Error)
    case fetchFailure(Error)
    case authFailure(String)
    case biometricUnavailable
    case biometricFailed(Error)
    case exportFailure(Error)
    case ocrFailure(String)
    case locationDenied

    var errorDescription: String? {
        switch self {
        case .saveFailure(let e):        return "Save failed: \(e.localizedDescription)"
        case .fetchFailure(let e):       return "Fetch failed: \(e.localizedDescription)"
        case .authFailure(let msg):      return msg
        case .biometricUnavailable:      return "Biometric authentication is not available."
        case .biometricFailed(let e):    return e.localizedDescription
        case .exportFailure(let e):      return "Export failed: \(e.localizedDescription)"
        case .ocrFailure(let msg):       return "Receipt scan failed: \(msg)"
        case .locationDenied:            return "Location access was denied. Enable it in Settings."
        }
    }
}
