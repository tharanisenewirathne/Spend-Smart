import SwiftUI

struct CategoryDisplayItem: Identifiable, Hashable {
    let id: UUID
    let name: String
    let iconName: String
    let colorHex: String
    let isDefault: Bool

    var color: Color { Color(hex: colorHex) }

    init(from entity: Category) {
        self.id       = entity.id ?? UUID()
        self.name     = entity.name ?? ""
        self.iconName = entity.iconName ?? "tag"
        self.colorHex = entity.colorHex ?? "#4CAF50"
        self.isDefault = entity.isDefault
    }
}

struct BudgetDisplayItem: Identifiable {
    let id: UUID
    let categoryName: String
    let categoryIcon: String
    let categoryColorHex: String
    let monthlyLimit: Double
    let amountUsed: Double
    let month: Date

    var amountRemaining: Double { max(0, monthlyLimit - amountUsed) }
    var percentUsed: Double {
        guard monthlyLimit > 0 else { return 0 }
        return min(1.0, amountUsed / monthlyLimit)
    }
    var isOverBudget: Bool { amountUsed > monthlyLimit }
    var categoryColor: Color { Color(hex: categoryColorHex) }
}
