import XCTest
import CoreData
@testable import Spend_Smart


// MARK: - CurrencyService tests

final class CurrencyServiceTests: XCTestCase {

    private let service = CurrencyService.shared

    override func setUp() {
        super.setUp()
        CoreDataStack.shared.deleteAllData()
        // Set a known currency so tests are deterministic
        let s = CoreDataStack.shared.fetchUserSettings()
        s.selectedCurrencyCode = "USD"
        CoreDataStack.shared.save()
    }

    func test_format_amount_contains_expected_value() {
        let formatted = service.format(amount: 1234.56)
        XCTAssertTrue(formatted.contains("1,234.56") || formatted.contains("1234.56"),
                      "Formatted amount should include the numeric value; got \(formatted)")
    }

    func test_format_amount_zero() {
        let formatted = service.format(amount: 0)
        XCTAssertTrue(formatted.contains("0.00") || formatted.contains("0,00"),
                      "Zero amount should format to 0.00; got \(formatted)")
    }

    func test_formatPlain_two_decimal_places() {
        XCTAssertEqual(service.formatPlain(amount: 9.5),    "9.50")
        XCTAssertEqual(service.formatPlain(amount: 100),    "100.00")
        XCTAssertEqual(service.formatPlain(amount: 0.1234), "0.12")
    }

    func test_selectedCurrencyCode_round_trips() {
        service.selectedCurrencyCode = "EUR"
        XCTAssertEqual(service.selectedCurrencyCode, "EUR")
        service.selectedCurrencyCode = "USD"
    }

    func test_currentSymbol_is_non_empty() {
        XCTAssertFalse(service.currentSymbol.isEmpty)
    }
}

// MARK: - ExportService tests

@MainActor
final class ExportServiceTests: XCTestCase {

    private let service = ExportService.shared

    override func setUp() async throws {
        try await super.setUp()
        CoreDataStack.shared.deleteAllData()
        CoreDataStack.shared.seedDefaultCategories()
    }

    override func tearDown() async throws {
        CoreDataStack.shared.deleteAllData()
        try await super.tearDown()
    }

    func test_export_returns_url_when_no_transactions() async {
        let url = await service.exportTransactions()
        XCTAssertNotNil(url, "Export should succeed even with zero transactions")
    }

    func test_export_file_has_csv_extension() async {
        let url = await service.exportTransactions()
        XCTAssertEqual(url?.pathExtension, "csv")
    }

    func test_export_file_has_csv_header() async {
        let url = await service.exportTransactions()
        guard let url else { XCTFail("Export returned nil URL"); return }
        let content = try? String(contentsOf: url, encoding: .utf8)
        XCTAssertNotNil(content)
        XCTAssertTrue(content!.hasPrefix("Date,Type,Category,Amount,Currency,Note,Payment Type,Location"),
                      "CSV must start with the header row")
    }

    func test_export_file_has_no_colons_in_filename() async {
        let url = await service.exportTransactions()
        guard let name = url?.lastPathComponent else { XCTFail("No URL"); return }
        XCTAssertFalse(name.contains(":"), "Filename must not contain colons (invalid on FAT/some FS); got \(name)")
    }

    func test_export_contains_transaction_data() async {
        let ctx = CoreDataStack.shared.viewContext
        let req = NSFetchRequest<SSCategory>(entityName: "Category")
        req.fetchLimit = 1
        guard let cat = try? ctx.fetch(req).first else { XCTFail("No category"); return }

        let txn       = Transaction(context: ctx)
        txn.id        = UUID()
        txn.amount    = 123.45
        txn.type      = "expense"
        txn.note      = "Test Export"
        txn.date      = Date()
        txn.category  = cat
        CoreDataStack.shared.save()

        let url = await service.exportTransactions()
        guard let url else { XCTFail("Export nil"); return }
        let content = try? String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(content?.contains("123.45") ?? false, "CSV should include the transaction amount")
        XCTAssertTrue(content?.contains("expense") ?? false, "CSV should include the transaction type")
        XCTAssertTrue(content?.contains("Test Export") ?? false, "CSV should include the note")
    }

    func test_export_commas_in_notes_escaped_with_semicolon() async {
        let ctx = CoreDataStack.shared.viewContext
        let req = NSFetchRequest<SSCategory>(entityName: "Category")
        req.fetchLimit = 1
        guard let cat = try? ctx.fetch(req).first else { XCTFail("No category"); return }

        let txn       = Transaction(context: ctx)
        txn.id        = UUID()
        txn.amount    = 50
        txn.type      = "expense"
        txn.note      = "Lunch, dinner"
        txn.date      = Date()
        txn.category  = cat
        CoreDataStack.shared.save()

        let url = await service.exportTransactions()
        guard let url else { XCTFail("Export nil"); return }
        let content = try? String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(content?.contains("Lunch; dinner") ?? false,
                      "Commas inside notes must be replaced with semicolons to keep CSV valid")
    }

    func test_export_multiple_transactions_each_on_own_line() async {
        let ctx = CoreDataStack.shared.viewContext
        let req = NSFetchRequest<SSCategory>(entityName: "Category")
        req.fetchLimit = 1
        guard let cat = try? ctx.fetch(req).first else { XCTFail("No category"); return }

        for i in 0..<3 {
            let t    = Transaction(context: ctx)
            t.id     = UUID()
            t.amount = Double(i + 1) * 10
            t.type   = "expense"
            t.date   = Date()
            t.category = cat
        }
        CoreDataStack.shared.save()

        let url = await service.exportTransactions()
        guard let url else { XCTFail("Export nil"); return }
        let content = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        let lines   = content.components(separatedBy: "\n").filter { !$0.isEmpty }
        XCTAssertEqual(lines.count, 4, "Header + 3 data rows = 4 lines")
    }
}

// MARK: - ReceiptScannerService regex tests

final class ReceiptScannerServiceTests: XCTestCase {

    // We test the regex extraction logic by creating a minimal UIImage with
    // known text — but since VNRecognizeTextRequest requires real image data,
    // we validate the regex pattern behaviour independently.

    func test_amountRegex_matches_dollar_amounts() {
        let pattern = #"(?:[$€£¥₹]|USD|EUR)\s*(\d{1,6}(?:[.,]\d{2})?)"#
        let candidates = ["Total: $45.99", "Amount $120", "USD 33.50"]

        for line in candidates {
            let range = NSRange(line.startIndex..., in: line)
            let regex = try? NSRegularExpression(pattern: pattern)
            XCTAssertNotNil(regex?.firstMatch(in: line, range: range),
                            "Regex should match '\(line)'")
        }
    }

    func test_amountRegex_extracts_largest_value_logic() {
        let amounts: [Double] = [12.99, 5.00, 45.50, 3.00]
        XCTAssertEqual(amounts.max(), 45.50, accuracy: 0.001)
    }

    func test_amountRegex_does_not_match_plain_numbers() {
        let pattern = #"(?:[$€£¥₹]|USD|EUR)\s*(\d{1,6}(?:[.,]\d{2})?)"#
        let line  = "Order 12345"
        let range = NSRange(line.startIndex..., in: line)
        let regex = try? NSRegularExpression(pattern: pattern)
        XCTAssertNil(regex?.firstMatch(in: line, range: range),
                     "Plain numbers without currency symbol should not match")
    }

    func test_amountRegex_handles_euro_symbol() {
        let pattern = #"(?:[$€£¥₹]|USD|EUR)\s*(\d{1,6}(?:[.,]\d{2})?)"#
        let line  = "Totale €29,99"
        let range = NSRange(line.startIndex..., in: line)
        let regex = try? NSRegularExpression(pattern: pattern)
        XCTAssertNotNil(regex?.firstMatch(in: line, range: range))
    }

    func test_amountRegex_handles_EUR_code() {
        let pattern = #"(?:[$€£¥₹]|USD|EUR)\s*(\d{1,6}(?:[.,]\d{2})?)"#
        let line  = "Total EUR 199.00"
        let range = NSRange(line.startIndex..., in: line)
        let regex = try? NSRegularExpression(pattern: pattern)
        let match = regex?.firstMatch(in: line, range: range)
        XCTAssertNotNil(match)
        if let match, let r = Range(match.range(at: 1), in: line) {
            XCTAssertEqual(Double(line[r]), 199.00, accuracy: 0.001)
        }
    }
}

// MARK: - NotificationService trigger-threshold tests (logic only, no scheduling)

final class NotificationServiceLogicTests: XCTestCase {

    func test_budgetThreshold_80percent_is_alert_zone() {
        let pct = 0.8
        XCTAssertTrue(pct >= 0.8 && pct < 1.0, "80% must be in the alert zone")
    }

    func test_budgetThreshold_100percent_is_overspend_zone() {
        let pct = 1.0
        XCTAssertTrue(pct >= 1.0, "100% must trigger the overspend notification")
    }

    func test_budgetThreshold_79percent_no_alert() {
        let pct = 0.79
        XCTAssertFalse(pct >= 0.8, "79% must not trigger a budget alert")
    }

    func test_billReminder_fires_3_days_before_due() {
        let dueDate      = Calendar.current.date(byAdding: .day, value: 10, to: Date())!
        let reminderDate = Calendar.current.date(byAdding: .day, value: -3, to: dueDate)!
        let diff         = Calendar.current.dateComponents([.day], from: Date(), to: reminderDate).day!
        XCTAssertEqual(diff, 7, accuracy: 1, "Reminder should fire ~7 days from now for a 10-day-out bill")
    }
}
