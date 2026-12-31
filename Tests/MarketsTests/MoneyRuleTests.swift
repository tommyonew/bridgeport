import Foundation
import Testing

let repository = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent()

/// The amounts in the other tests catch most binary fractions, but not one that is wrong for a single amount only.
@Test func marketsHasNoBinaryFractions() throws {
    let folder = repository.appending(path: "Sources/Markets")
    let files = try FileManager.default.subpathsOfDirectory(atPath: folder.path).filter { $0.hasSuffix(".swift") }
    #expect(files.count >= 7)
    for file in files {
        let text = try String(contentsOf: folder.appending(path: file), encoding: .utf8)
        #expect(binaryFractions(in: text) == [], "\(file)")
    }
}

@Test(arguments: [
    "let total: Double = 0", "Double(price.text)", "x as Float", "Float32(1)", "CGFloat(1)", "NumberFormatter()",
    "number.doubleValue", "NSDecimalNumber(decimal: x).floatValue", "price.value.formatted()", "\"\\(Double(x))\"",
    "Decimal.FormatStyle()", "String(format: \"%.2f\", x)", "let rate: Decimal = 0.07", "value * 1.005", "x = 1e-3",
])
func everyWayToABinaryFractionIsFound(line: String) {
    #expect(binaryFractions(in: "import Foundation\n\(line)\nlet y = 1") != [])
}

@Test(arguments: [
    "Amount(\"26.8\")", "/// From -0.4 to 1.25, never a Double.", "10_000 + step", "0x9E37_79B9_7F4A_7C15", "0...8",
    "quote.coin", "doubled", "floating", "format.decimals",
])
func wholeNumbersAndTextsAreNoBinaryFractions(line: String) {
    #expect(binaryFractions(in: "import Foundation\n\(line)\nlet y = 1") == [])
}

/// A number with a point in the code is one too: Swift makes a `Decimal` from it by way of a `Double`.
private func binaryFractions(in text: String) -> [String] {
    let code = text.replacing(/\/\/.*/, with: "")
    let types = /\b(?:Double|CGFloat|Float\d*|NumberFormatter|FormatStyle|formatted|doubleValue|floatValue)\b/
    let numbers = /\b\d[\d_]*(?:\.\d|[eE]-?\d)/
    let codeWithoutTexts = code.replacing(/"[^"\n]*"/, with: "")
    let found = code.matches(of: types.wordBoundaryKind(.simple)) + code.matches(of: /String\(format:/)
        + codeWithoutTexts.matches(of: numbers.wordBoundaryKind(.simple))
    return found.map { String($0.output) }
}
