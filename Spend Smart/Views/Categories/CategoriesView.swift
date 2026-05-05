import SwiftUI

struct CategoriesView: View {
    @State private var vm = CategoryViewModel()
    @State private var showAdd = false

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            List {
                ForEach(vm.categories) { cat in
                    NavigationLink {
                        CategoryDetailView(category: cat)
                            .onDisappear { vm.fetch() }
                    } label: {
                        CategoryRow(category: cat, vm: vm)
                    }
                    .listRowBackground(DesignSystem.Colors.surface)
                    .listRowSeparator(.hidden)
                }
                .onDelete { offsets in
                    offsets.forEach { vm.delete(vm.categories[$0]) }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Budgets")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(DesignSystem.Colors.background, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showAdd = true } label: {
                    Image(systemName: "plus")
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddCategoryView()
                .onDisappear { vm.fetch() }
        }
        .onAppear { vm.fetch() }
    }
}

struct CategoryRow: View {
    let category: Category
    let vm: CategoryViewModel

    private var spent: Double { vm.monthlySpent(for: category) }

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ZStack {
                Circle()
                    .fill(Color(hex: category.colorHex ?? "#4CAF50").opacity(0.2))
                    .frame(width: 44, height: 44)
                Image(systemName: category.iconName ?? "tag")
                    .font(.system(size: 18))
                    .foregroundStyle(Color(hex: category.colorHex ?? "#4CAF50"))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(category.name ?? "")
                    .font(DesignSystem.Typography.cardTitle())
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                if let budget = category.budget {
                    let pct = min(1.0, spent / budget.monthlyLimit)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(DesignSystem.Colors.surfaceElevated)
                                .frame(height: 5)
                            RoundedRectangle(cornerRadius: 3)
                                .fill(pct >= 1 ? DesignSystem.Colors.expense : Color(hex: category.colorHex ?? "#4CAF50"))
                                .frame(width: geo.size.width * CGFloat(pct), height: 5)
                        }
                    }
                    .frame(height: 5)

                    Text("\(CurrencyService.shared.format(amount: spent)) of \(CurrencyService.shared.format(amount: budget.monthlyLimit))")
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                } else {
                    Text("No budget set")
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textTertiary)
                }
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }
}

struct AddCategoryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name     = ""
    @State private var iconName = "tag"
    @State private var colorHex = "#22C55E"
    @State private var vm = CategoryViewModel()

    private let icons = ["tag", "fork.knife", "car.fill", "house.fill", "tv.fill", "bag.fill", "heart.fill", "book.fill", "airplane", "gamecontroller.fill", "music.note", "gift.fill", "cart.fill", "dumbbell.fill", "stethoscope"]
    private let colors = ["#22C55E", "#EF4444", "#F59E0B", "#3B82F6", "#8B5CF6", "#EC4899", "#14B8A6", "#F97316", "#06B6D4", "#84CC16"]

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background.ignoresSafeArea()

                VStack(spacing: DesignSystem.Spacing.lg) {
                    SSTextField(placeholder: "Category name", text: $name)

                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        Text("Icon").font(DesignSystem.Typography.caption()).foregroundStyle(DesignSystem.Colors.textSecondary)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                            ForEach(icons, id: \.self) { icon in
                                Button {
                                    iconName = icon
                                } label: {
                                    Image(systemName: icon)
                                        .font(.system(size: 22))
                                        .frame(width: 48, height: 48)
                                        .background(iconName == icon ? Color(hex: colorHex) : DesignSystem.Colors.surfaceElevated)
                                        .foregroundStyle(iconName == icon ? .white : DesignSystem.Colors.textSecondary)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        Text("Color").font(DesignSystem.Typography.caption()).foregroundStyle(DesignSystem.Colors.textSecondary)
                        HStack(spacing: 12) {
                            ForEach(colors, id: \.self) { hex in
                                Button {
                                    colorHex = hex
                                } label: {
                                    Circle()
                                        .fill(Color(hex: hex))
                                        .frame(width: 32, height: 32)
                                        .overlay(
                                            Circle().stroke(.white, lineWidth: colorHex == hex ? 2 : 0)
                                        )
                                }
                            }
                        }
                    }

                    Spacer()

                    SSButton("Add Category") {
                        guard !name.isEmpty else { return }
                        vm.addCategory(name: name, iconName: iconName, colorHex: colorHex)
                        dismiss()
                    }
                }
                .padding(DesignSystem.Spacing.md)
            }
            .navigationTitle("New Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
