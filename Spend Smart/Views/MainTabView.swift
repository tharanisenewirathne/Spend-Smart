import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: Tab = .home
    @State private var showAddTransaction = false

    enum Tab: Int {
        case home, add, reports, settings
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                DashboardView(showAddTransaction: $showAddTransaction)
                    .tag(Tab.home)
                    .toolbar(.hidden, for: .tabBar)

                Color.clear
                    .tag(Tab.add)
                    .toolbar(.hidden, for: .tabBar)

                ReportsView()
                    .tag(Tab.reports)
                    .toolbar(.hidden, for: .tabBar)

                SettingsView()
                    .tag(Tab.settings)
                    .toolbar(.hidden, for: .tabBar)
            }

            customTabBar
        }
        .ignoresSafeArea(.keyboard)
        .sheet(isPresented: $showAddTransaction) {
            AddTransactionView()
        }
        .onChange(of: selectedTab) { _, tab in
            if tab == .add {
                selectedTab = .home
                showAddTransaction = true
            }
        }
    }

    private var customTabBar: some View {
        HStack(spacing: 0) {
            tabItem(icon: "house.fill",   label: "Home",     tab: .home)
            Spacer()
            tabItem(icon: "chart.bar.fill", label: "Reports", tab: .reports)
            Spacer()

            Button {
                showAddTransaction = true
            } label: {
                ZStack {
                    Circle()
                        .fill(DesignSystem.Colors.accent)
                        .frame(width: 52, height: 52)
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .offset(y: -4)

            Spacer()
            tabItem(icon: "gearshape.fill", label: "Settings", tab: .settings)
        }
        .padding(.horizontal, 32)
        .padding(.top, 12)
        .padding(.bottom, 28)
        .background(
            DesignSystem.Colors.surface
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func tabItem(icon: String, label: String, tab: Tab) -> some View {
        Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                Text(label)
                    .font(DesignSystem.Typography.caption())
            }
            .foregroundStyle(
                selectedTab == tab ? DesignSystem.Colors.accent : DesignSystem.Colors.textTertiary
            )
        }
    }
}

#Preview {
    MainTabView()
        .environment(\.managedObjectContext, CoreDataStack.shared.viewContext)
}
