import SwiftUI

struct CurrencySelectorView: View {
    @Binding var selectedCode: String
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private var filtered: [CurrencyItem] {
        if searchText.isEmpty { return CurrencyItem.all }
        let q = searchText.lowercased()
        return CurrencyItem.all.filter {
            $0.code.lowercased().contains(q) || $0.name.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background.ignoresSafeArea()

                List(filtered) { item in
                    Button {
                        selectedCode = item.code
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.code)
                                    .font(DesignSystem.Typography.cardTitle())
                                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                                Text(item.name)
                                    .font(DesignSystem.Typography.caption())
                                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                            }
                            Spacer()
                            Text(item.symbol)
                                .font(DesignSystem.Typography.body())
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                            if item.code == selectedCode {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(DesignSystem.Colors.accent)
                            }
                        }
                    }
                    .listRowBackground(DesignSystem.Colors.surface)
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Select Currency")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search currencies")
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
