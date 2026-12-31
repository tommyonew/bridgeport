import Foundation
import Testing

@Test func onlyMarketsNamesACountry() throws {
    let sources = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appending(path: "Sources")
    var modulesRead: Set<String> = []
    var marketsNamesOne = false
    for path in try FileManager.default.subpathsOfDirectory(atPath: sources.path) {
        // A folder has no content, and a picture is no text.
        guard let content = FileManager.default.contents(atPath: sources.appending(path: path).path),
            let text = String(data: content, encoding: .utf8)
        else { continue }
        let names = countryNames(in: text)
        if path.hasPrefix("Markets/") {
            marketsNamesOne = marketsNamesOne || !names.isEmpty
        } else {
            #expect(names == [], "\(path)")
            modulesRead.insert(String(path.prefix { $0 != "/" }))
        }
    }
    #expect(modulesRead.isSuperset(of: ["BridgeContract", "BridgeHost", "BridgeWeb", "OrderPage", "TradeFeature"]))
    #expect(marketsNamesOne)
}

@Test(arguments: [
    "if market == .indonesia {", "let isTurkey = true", "// only in Türkiye", "TÜRKİYE", "Indonesian texts",
    "case turkish", "const rupiah = 1;", "format.lira", "let turkishLira = 2", "sign: \"₺\"", "\"Rp\"", "Rp15.675",
    "\"IDR\"", "priceInIDR", "idrFormat", "currency === 'TRY'", "case TRY", "1.250,50 \"TL\"", "region == \"ID\"",
    "region === 'TR'", "\"TUR\"", "new Intl.NumberFormat('id-ID')", "Locale(identifier: \"tr_TR\")", "lang=\"en-ID\"",
])
func everyWayToNameACountryIsFound(line: String) {
    #expect(countryNames(in: "import Foundation\n\(line)\nlet x = 1") != [])
}

@Test(arguments: [
    "case en, id, tr", "Language.id", "order.id", "public let id: OrderID", "\"orderId\": id", "<tr><td>",
    "language === \"tr\" || language === \"id\"", "<html lang=\"tr\">", "try body.read()", "TRY_AGAIN", "retry",
    "Try again", "Tekrar dene", "init(ID: UUID)", "RPC", "bilirabi",
])
func wordsThatOnlyLookLikeACountryAreFine(line: String) {
    #expect(countryNames(in: "import Foundation\n\(line)\nlet x = 1") == [])
}

/// Names of countries, their people and their currencies in the three languages, and codes where they can't mean
/// anything else. The codes `id` and `tr` in small letters are languages.
private func countryNames(in text: String) -> [String] {
    let patterns = [
        /indones|endonez|turk(?:ey|ish|iye|i\b)|türk|rupiah/.ignoresCase(),
        /\blira|Lira|\bLIRA|₺|\bRp(?![a-z])/,
        /(?:\b|[a-z])(?:IDR|TRY)\b|\bidr(?![a-z])/,
        /["'`](?:ID|TR|IDN|TUR|TL)["'`]/,
        /\b(?:en|id|tr)[-_](?:ID|TR)\b/,
    ]
    // By default, a regex takes `format.lira` for one word.
    return patterns.flatMap { text.matches(of: $0.wordBoundaryKind(.simple)).map { String($0.output) } }
}
