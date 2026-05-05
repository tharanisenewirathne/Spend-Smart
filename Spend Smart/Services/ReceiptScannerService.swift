import Vision
import UIKit

final class ReceiptScannerService {
    static let shared = ReceiptScannerService()
    private init() {}

    func extractAmount(from image: UIImage) async -> Double? {
        guard let cgImage = image.cgImage else { return nil }
        return await withCheckedContinuation { cont in
            let req = VNRecognizeTextRequest { request, _ in
                let candidates = request.results?
                    .compactMap { ($0 as? VNRecognizedTextObservation)?.topCandidates(1).first?.string } ?? []

                let pattern = #"(?:[$€£¥₹]|USD|EUR)\s*(\d{1,6}(?:[.,]\d{2})?)"#
                let regex = try? NSRegularExpression(pattern: pattern)
                var amounts: [Double] = []

                for line in candidates {
                    let range = NSRange(line.startIndex..., in: line)
                    if let match = regex?.firstMatch(in: line, range: range) {
                        let numRange = Range(match.range(at: 1), in: line)
                        if let r = numRange {
                            let numStr = line[r].replacingOccurrences(of: ",", with: ".")
                            if let v = Double(numStr) { amounts.append(v) }
                        }
                    }
                }
                cont.resume(returning: amounts.max())
            }
            req.recognitionLevel = .accurate
            req.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try? handler.perform([req])
        }
    }
}
