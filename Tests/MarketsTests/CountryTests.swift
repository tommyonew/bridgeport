import Foundation
import Testing

/// A net for mistakes and no proof: there are more ways to write a country than this search knows.
@Test func onlyMarketsNamesACountry() throws {
    let sources = repository.appending(path: "Sources")
    #expect(try countries(below: sources, except: "Markets") == [])
    #expect(try countries(below: sources.appending(path: "Markets")) != [])
    let modules = try FileManager.default.contentsOfDirectory(atPath: sources.path)
    #expect(Set(modules).isSuperset(of: ["BridgeContract", "BridgeHost", "BridgeWeb", "OrderPage", "TradeFeature"]))
    // The files that the page is built from. Its tests may name a country.
    for folder in ["bridge", "page"].map({ repository.appending(path: "Web/\($0)") })
    where FileManager.default.fileExists(atPath: folder.path) {
        #expect(try countries(below: folder) == [])
    }
}

@Test func aFileNameAndAFileThatIsNoTextAreNotSkipped() throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: "bridgeport-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder.appending(path: "page"), withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try Data("let x = 1".utf8).write(to: folder.appending(path: "Turkey.swift"))
    try Data("let x = '₺'".utf8).write(to: folder.appending(path: "page/amount.js"))
    try Data([0x89, 0x50, 0x4E, 0x47, 0xFF]).write(to: folder.appending(path: "page/picture.png"))
    try Data("let x = 1".utf8).write(to: folder.appending(path: "page/fine.js"))
    let expected = ["Turkey.swift: Turkey", "page/amount.js: ₺", "page/picture.png: can't be read as text"]
    #expect(try countries(below: folder).sorted() == expected)
    #expect(try countries(below: folder, except: "page") == ["Turkey.swift: Turkey"])
}

@Test(arguments: [
    "if market == .indonesia {", "let isTurkey = true", "// only in Türkiye", "TÜRKİYE", "Indonesian texts",
    "case turkish", "const rupiah = 1;", "format.lira", "let turkishLira = 2", "sign: \"₺\"", "\"Rp\"", "Rp15.675",
    "\"IDR\"", "priceInIDR", "idrFormat", "currency === 'TRY'", "case TRY", "1.250,50 \"TL\"", "region == \"ID\"",
    "region === 'TR'", "\"TUR\"", "new Intl.NumberFormat('id-ID')", "Locale(identifier: \"tr_TR\")",
    "lang=\"en-ID\"", "IDRFormat", "IDR_FORMAT", "FORMAT_IDR", "idr_format", "TRYFormat", "priceInTRY",
    "Currency.TRY", "100 TL", "100 TRY", "lang=\"tr-tr\"", "Asia/Jakarta", "Europe/Istanbul", "İstanbul",
    "50 kuruş", "🇮🇩", "🇹🇷", "'\\u20ba'", "'\\u{20BA}'", "&#x20ba;", "country: \"TR\"",
    "Locale.current.region?.identifier == \"TR\"", "case \"ID\":", "[\"ID\", \"TR\"].contains(code)", "[\"ID\": 0]",
    "code == \"TR\"", "market === \"TR\"", "region: .init(\"TR\")",
    // Harmless, but better a false alarm that everybody sees than a country that nobody sees.
    "label: \"ID\"", "tagName === \"TR\"",
])
func everyWayToNameACountryIsFound(line: String) {
    #expect(countryNames(in: "import Foundation\n\(line)\nlet x = 1") != [])
}

@Test(arguments: [
    "case en, id, tr", "Language.id", "order.id", "public let id: OrderID", "\"orderId\": id", "<tr><td>",
    "language === \"tr\" || language === \"id\"", "<html lang=\"tr\">", "try body.read()", "TRY_AGAIN", "retry",
    "Try again", "Tekrar dene", "init(ID: UUID)", "RPC", "bilirabi",
    "// TRY AGAIN", "\"TRY AGAIN\"", "MAX_RETRY", "Türkçe", "TTL", "60 TTL", "type IDREF",
])
func wordsThatOnlyLookLikeACountryAreFine(line: String) {
    #expect(countryNames(in: "import Foundation\n\(line)\nlet x = 1") == [])
}

/// Looks into every file and at its name. A file that can't be read as text is a finding too, so nothing is skipped.
private func countries(below folder: URL, except excluded: String? = nil) throws -> [String] {
    var found: [String] = []
    for path in try FileManager.default.subpathsOfDirectory(atPath: folder.path) {
        // The Finder writes this one by itself, and it is not in git.
        if path.split(separator: "/").first.map(String.init) == excluded || path.hasSuffix(".DS_Store") { continue }
        found += countryNames(in: path).map { "\(path): \($0)" }
        let file = folder.appending(path: path)
        if try file.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true { continue }
        if let text = String(data: try Data(contentsOf: file), encoding: .utf8) {
            found += countryNames(in: text).map { "\(path): \($0)" }
        } else {
            found.append("\(path): can't be read as text")
        }
    }
    return found
}

/// Names of countries, their people, cities and currencies in the three languages, and their codes. In quotes, `"ID"` and
/// `"TR"` always count, also where they are harmless. The codes `id` and `tr` in small letters are languages.
private func countryNames(in text: String) -> [String] {
    let patterns = [
        /indones|endonez|turk(?:ey|ish|iye|i\b)|türk(?!çe)|🇮🇩|🇹🇷/.ignoresCase(),
        /rupiah|kuruş|jakarta|istanbul|İstanbul/.ignoresCase(),
        /\blira|Lira|\bLIRA|₺|\bRp(?![a-z])/,
        /(?:\\u\{?|#x)20ba/.ignoresCase(),
        /(?:\b|[a-z_])IDR(?![A-Z]{2}|[a-z])|(?:\b|_)idr(?![a-z])/,
        /["'`]TRY["'`]|\.TRY\b|\bcase TRY\b|[a-z]TRY\b|\bTRY(?=[A-Z][a-z])|\d\s?(?:TRY|TL)\b/,
        /["'`](?:ID|TR|IDN|TUR|TL)["'`]/,
        /\b(?:en|id|tr)[-_](?:ID|TR)\b|["'`](?:en|id|tr)-(?:id|tr)["'`]/,
    ]
    // By default, a regex takes `format.lira` for one word.
    return patterns.flatMap { text.matches(of: $0.wordBoundaryKind(.simple)).map { String($0.output) } }
}
