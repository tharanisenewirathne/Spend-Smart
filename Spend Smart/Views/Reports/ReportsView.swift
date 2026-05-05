import SwiftUI
import Charts

struct ReportsView: View {
    @State private var vm = ReportsViewModel()
    @State private var selectedBarDay: Int?
    @State private var selectedSector: String?

    private let monthFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMMM yyyy"; return f
    }()
    private let dayFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEEE"; return f
    }()

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
                    navigationHeader
                    periodSelector
                    totalCards
                    dailySpendingChart
                    categoryBreakdown
                    topSpendingDays
                    Spacer().frame(height: 100)
                }
                .padding(.horizontal, DesignSystem.Spacing.md)
                .padding(.top, DesignSystem.Spacing.md)
            }
        }
        .onAppear { vm.refresh() }
        .onChange(of: vm.selectedPeriod) { _, _ in vm.refresh() }
    }

    private var navigationHeader: some View {
        HStack {
            Text("Reports")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(DesignSystem.Colors.textPrimary)
            Spacer()
        }
    }

    private var monthNavigator: some View {
        HStack {
            Button { vm.prevMonth() } label: {
                Image(systemName: "chevron.left")
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .padding(8)
            }
            Spacer()
            Text(monthFormatter.string(from: vm.selectedMonth))
                .font(DesignSystem.Typography.cardTitle())
                .foregroundStyle(DesignSystem.Colors.textPrimary)
            Spacer()
            Button { vm.nextMonth() } label: {
                Image(systemName: "chevron.right")
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .padding(8)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, DesignSystem.Spacing.md)
        .background(DesignSystem.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
    }

    private var periodSelector: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            monthNavigator

            HStack(spacing: 0) {
                ForEach(TimePeriod.allCases) { period in
                    Button {
                        vm.selectedPeriod = period
                    } label: {
                        Text(period.rawValue)
                            .font(DesignSystem.Typography.chip())
                            .foregroundStyle(vm.selectedPeriod == period ? .white : DesignSystem.Colors.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                vm.selectedPeriod == period ? DesignSystem.Colors.accent : Color.clear
                            )
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(4)
            .background(DesignSystem.Colors.surfaceElevated)
            .clipShape(Capsule())
        }
    }

    private var totalCards: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            totalCard(
                label: "Total Spent",
                amount: vm.totalSpent,
                bg: DesignSystem.Colors.expenseCard,
                fg: DesignSystem.Colors.expense
            )
            totalCard(
                label: "Total Income",
                amount: vm.totalIncome,
                bg: DesignSystem.Colors.incomeCard,
                fg: DesignSystem.Colors.income
            )
        }
    }

    private func totalCard(label: String, amount: Double, bg: Color, fg: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(DesignSystem.Typography.caption())
                .foregroundStyle(fg)
            Text(CurrencyService.shared.format(amount: amount))
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(DesignSystem.Colors.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignSystem.Spacing.md)
        .background(bg)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.large))
    }

    private var dailySpendingChart: some View {
        SSCard {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                Text("Daily Spending")
                    .font(DesignSystem.Typography.sectionHeader())
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Chart(vm.dailySpending) { item in
                    BarMark(
                        x: .value("Day", item.day),
                        y: .value("Amount", item.amount)
                    )
                    .foregroundStyle(
                        selectedBarDay == item.day
                            ? DesignSystem.Colors.accent
                            : DesignSystem.Colors.expense.opacity(0.8)
                    )
                    .cornerRadius(4)
                }
                .frame(height: 180)
                .chartXAxis {
                    AxisMarks(values: .stride(by: 5)) { value in
                        AxisValueLabel {
                            Text("\(value.as(Int.self) ?? 0)")
                                .font(DesignSystem.Typography.caption())
                                .foregroundStyle(DesignSystem.Colors.textTertiary)
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks { value in
                        AxisValueLabel {
                            if let v = value.as(Double.self) {
                                Text(CurrencyService.shared.format(amount: v))
                                    .font(DesignSystem.Typography.caption())
                                    .foregroundStyle(DesignSystem.Colors.textTertiary)
                            }
                        }
                    }
                }
                .chartOverlay { proxy in
                    GeometryReader { geo in
                        Rectangle().fill(.clear).contentShape(Rectangle())
                            .onTapGesture { loc in
                                if let day: Int = proxy.value(atX: loc.x) {
                                    selectedBarDay = selectedBarDay == day ? nil : day
                                }
                            }
                    }
                }

                if let day = selectedBarDay,
                   let item = vm.dailySpending.first(where: { $0.day == day }) {
                    HStack {
                        Text("Day \(day):")
                            .font(DesignSystem.Typography.caption())
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                        Text(CurrencyService.shared.format(amount: item.amount))
                            .font(DesignSystem.Typography.chip())
                            .foregroundStyle(DesignSystem.Colors.expense)
                    }
                }
            }
        }
    }

    private var categoryBreakdown: some View {
        SSCard {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                HStack {
                    Text("Category Breakdown")
                        .font(DesignSystem.Typography.sectionHeader())
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                    Spacer()
                    NavigationLink("Insights") {
                        ReportsInsightsView(vm: vm)
                    }
                    .font(DesignSystem.Typography.body())
                    .foregroundStyle(DesignSystem.Colors.accent)
                }

                if vm.categoryBreakdown.isEmpty {
                    Text("No expense data for this period.")
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                } else {
                    HStack(spacing: DesignSystem.Spacing.lg) {
                        donutChart
                        categoryLegend
                    }
                }
            }
        }
    }

    private var donutChart: some View {
        Chart(vm.categoryBreakdown) { item in
            SectorMark(
                angle: .value("Amount", item.amount),
                innerRadius: .ratio(0.55),
                outerRadius: selectedSector == item.name ? .ratio(1.0) : .ratio(0.9)
            )
            .foregroundStyle(Color(hex: item.colorHex))
            .opacity(selectedSector == nil || selectedSector == item.name ? 1.0 : 0.4)
        }
        .frame(width: 130, height: 130)
        .chartOverlay { proxy in
            GeometryReader { geo in
                Rectangle().fill(.clear).contentShape(Rectangle())
                    .onTapGesture { loc in
                        let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
                        let dx = loc.x - center.x; let dy = loc.y - center.y
                        let angle = atan2(dy, dx) * (180 / .pi) + 90
                        let normalised = angle < 0 ? angle + 360 : angle
                        var cumulative = 0.0
                        let total = vm.totalSpent
                        for item in vm.categoryBreakdown {
                            let share = (item.amount / total) * 360
                            cumulative += share
                            if normalised <= cumulative {
                                selectedSector = (selectedSector == item.name) ? nil : item.name
                                break
                            }
                        }
                    }
            }
        }
    }

    private var categoryLegend: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(vm.categoryBreakdown.prefix(5)) { item in
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color(hex: item.colorHex))
                        .frame(width: 10, height: 10)
                    Text(item.name)
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                    Spacer()
                    Text(CurrencyService.shared.format(amount: item.amount))
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
            }
        }
    }

    private var topSpendingDays: some View {
        SSCard {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                Text("Top Spending Days")
                    .font(DesignSystem.Typography.sectionHeader())
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                ForEach(vm.topSpendingDays) { day in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(day.date.formatted(.dateTime.month(.wide).day()))
                                .font(DesignSystem.Typography.body())
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                            Text(dayFormatter.string(from: day.date))
                                .font(DesignSystem.Typography.caption())
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                        }
                        Spacer()
                        Text(CurrencyService.shared.format(amount: day.amount))
                            .font(DesignSystem.Typography.transactionAmount())
                            .foregroundStyle(DesignSystem.Colors.expense)
                    }
                    .padding(.vertical, 4)
                }

                if vm.topSpendingDays.isEmpty {
                    Text("No data available.")
                        .font(DesignSystem.Typography.caption())
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
            }
        }
    }
}

struct ReportsInsightsView: View {
    let vm: ReportsViewModel

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: DesignSystem.Spacing.lg) {
                    ForEach(vm.categoryBreakdown) { item in
                        SSCard {
                            HStack {
                                Circle()
                                    .fill(Color(hex: item.colorHex))
                                    .frame(width: 14, height: 14)
                                Text(item.name)
                                    .font(DesignSystem.Typography.cardTitle())
                                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(CurrencyService.shared.format(amount: item.amount))
                                        .font(DesignSystem.Typography.cardTitle())
                                        .foregroundStyle(DesignSystem.Colors.expense)
                                    Text("\(String(format: "%.1f", item.percent))%")
                                        .font(DesignSystem.Typography.caption())
                                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                                }
                            }
                        }
                    }
                    Spacer().frame(height: 60)
                }
                .padding(DesignSystem.Spacing.md)
            }
        }
        .navigationTitle("Insights")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(DesignSystem.Colors.background, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
