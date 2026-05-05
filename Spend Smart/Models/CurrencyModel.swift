import Foundation

struct CurrencyItem: Identifiable, Hashable {
    let code: String
    let name: String
    let symbol: String
    var id: String { code }

    static let all: [CurrencyItem] = {
        let locales = Locale.availableIdentifiers
        var seen = Set<String>()
        var result: [CurrencyItem] = []
        for id in locales {
            let locale = Locale(identifier: id)
            guard let code = locale.currency?.identifier,
                  !seen.contains(code) else { continue }
            seen.insert(code)
            let name = Locale.current.localizedString(forCurrencyCode: code) ?? code
            let symbol = locale.currencySymbol ?? code
            result.append(CurrencyItem(code: code, name: name, symbol: symbol))
        }
        return result.sorted { $0.code < $1.code }
    }()

    static func item(for code: String) -> CurrencyItem {
        all.first { $0.code == code } ?? CurrencyItem(code: code, name: code, symbol: code)
    }
}
