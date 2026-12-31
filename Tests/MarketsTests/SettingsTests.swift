import BridgeContract
import Foundation
import Markets
import Testing

/// Settings that can be changed one by one. They start as those of a version, with one coin whose price fits every
/// number of decimals in these tests. So nothing else can be the reason when a change is refused.
struct Settings {
    var languages: [Language]
    var currency: String
    var sign: String
    var group: String
    var decimal: String
    var decimals: Int
    var orderTypes: [OrderType]
    var notices: [AppText]
    var coins = [Coin("KOI", name: "Koi", startPrice: "1000")]

    init(of version: LocalVersion) {
        languages = version.languages
        currency = version.currency
        (sign, group) = (version.format.sign, version.format.group)
        (decimal, decimals) = (version.format.decimal, version.format.decimals)
        orderTypes = version.orderTypes
        notices = version.notices
    }

    var version: LocalVersion? {
        LocalVersion(
            languages: languages, currency: currency,
            format: AmountFormat(sign: sign, group: group, decimal: decimal, decimals: decimals),
            percentSign: .afterTheNumber, orderTypes: orderTypes, notices: notices, coins: coins
        )
    }
}

struct Change: Sendable, CustomTestStringConvertible {
    let testDescription: String
    let make: @Sendable (inout Settings) -> Void

    init(_ about: String, _ make: @escaping @Sendable (inout Settings) -> Void) {
        testDescription = about
        self.make = make
    }
}

private let faults = [
    Change("no English") { $0.languages.removeAll { $0 == .en } },
    Change("a language twice") { $0.languages.append(.en) },
    Change("no currency") { $0.currency = "" },
    Change("a blank currency") { $0.currency = " " },
    Change("no sign for the decimals") { $0.decimal = "" },
    Change("one sign for group and decimals") { $0.group = $0.decimal },
    Change("an unknown sign for the decimals") { $0.decimal = "·" },
    Change("a space for the decimals") { ($0.group, $0.decimal) = ("", " ") },
    Change("a digit for the group") { $0.group = "0" },
    Change("two spaces for the group") { $0.group = "  " },
    Change("a digit in the sign") { $0.sign = "Rp1" },
    Change("a digit of another script in the sign") { $0.sign = "٣" },
    Change("a plus in the sign") { $0.sign = "+" },
    Change("a minus in the sign") { $0.sign = "-$" },
    Change("a real minus in the sign") { $0.sign = "\u{2212}" },
    Change("a wide plus in the sign") { $0.sign = "\u{ff0b}" },
    Change("plus or minus in the sign") { $0.sign = "±" },
    Change("a hidden mark that turns the text around") { $0.sign = "$\u{202e}" },
    Change("a plus behind the sign") { $0.sign = "$+" },
    Change("a wide plus behind the sign") { $0.sign = "$\u{ff0b}" },
    Change("plus or minus behind the sign") { $0.sign = "$±" },
    Change("a hidden line break behind the sign") { $0.sign = "Rp\u{2028}" },
    Change("a hidden end of a paragraph behind the sign") { $0.sign = "Rp\u{2029}" },
    Change("only a point as the sign") { $0.sign = "." },
    Change("only a comma as the sign") { $0.sign = "," },
    Change("a line break in the sign") { $0.sign = "Rp\n" },
    Change("a line break of two characters in the sign") { $0.sign = "Rp\r\n" },
    Change("decimals below zero") { $0.decimals = -1 },
    Change("nine decimals") { $0.decimals = 9 },
    Change("no order type") { $0.orderTypes = [] },
    Change("an order type twice") { $0.orderTypes.append($0.orderTypes[0]) },
    Change("no notice") { $0.notices = [] },
    Change("a notice twice") { $0.notices.append($0.notices[0]) },
    Change("no coin") { $0.coins = [] },
    Change("a coin that was written wrongly") { $0.coins.append(nil) },
    Change("a coin twice") { $0.coins.append(Coin("KOI", name: "Another", startPrice: "2000")) },
    Change("a price with too many decimals") { $0.setPrice("1000.125", decimals: 2) },
    Change("a whole price that never moves") { $0.setPrice("99", decimals: 0) },
    Change("a price that never moves") { $0.setPrice("0.99", decimals: 2) },
]

private let otherSettings = [
    Change("nothing changed") { _ in },
    Change("points for the decimals") { ($0.group, $0.decimal) = (",", ".") },
    Change("spaces for the group") { $0.group = " " },
    Change("no-break spaces for the group") { $0.group = "\u{a0}" },
    Change("no groups") { $0.group = "" },
    Change("a sign with a point and a space") { $0.sign = "Rs. " },
    Change("no sign") { $0.sign = "" },
    Change("eight decimals") { $0.decimals = 8 },
    Change("the lowest whole price that moves") { $0.setPrice("100", decimals: 0) },
    Change("the lowest price that moves") { $0.setPrice("1", decimals: 2) },
    Change("the highest price") { $0.setPrice("999999999999.99", decimals: 2) },
]

extension Settings {
    fileprivate mutating func setPrice(_ price: String, decimals: Int) {
        self.decimals = decimals
        coins = [Coin("KOI", name: "Koi", startPrice: price)]
    }
}

@Test(arguments: faults, ["indonesia", "turkey", "a third version"])
func settingsThatDoNotFitTogetherGiveNoVersion(fault: Change, word: String) throws {
    var settings = Settings(of: try #require(LocalVersion.named(word) ?? island))
    #expect(settings.version != nil, "without the fault, nothing else is wrong")
    fault.make(&settings)
    #expect(settings.version == nil)
}

@Test(arguments: otherSettings, ["indonesia", "turkey", "a third version"])
func otherSettingsThatFitGiveAVersion(change: Change, word: String) throws {
    var settings = Settings(of: try #require(LocalVersion.named(word) ?? island))
    change.make(&settings)
    #expect(settings.version != nil)
}
