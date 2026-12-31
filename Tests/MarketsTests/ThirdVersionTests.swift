import BridgeContract
import Foundation
import Testing

@testable import Markets

/// Everything that a third version needs. If it ever takes more than this, the difference is in the wrong place.
private let island = LocalVersion(
    languages: [.en],
    currency: "XTS",
    format: AmountFormat(sign: "¤", group: " ", decimal: ".", decimals: 3),
    percentSign: .afterTheNumber,
    orderTypes: [.market],
    notices: [.noAdvice],
    coins: [
        Coin("KOI", name: "Koi", startPrice: "1250.125"),
        Coin("SHELL", name: "Shell", startPrice: "7.5"),
    ]
)

@Test func aThirdVersionTakesOnlySettings() throws {
    let island = try #require(island)
    #expect(island.language(for: ["id-ID", "tr-TR"]) == .en)
    #expect(island.notices.map { $0.written(in: .en) } == ["This is not investment advice."])
    let price = try #require(island.coins.first).startPrice
    #expect(island.format.text(for: price) == "¤1 250.125")
    // 1250.125 times 0.5 is 625.0625.
    let total = try #require(Amount("625.063"))
    #expect(island.total(price: price, quantity: try #require(Amount("0.5"))) == .amount(total))
    var prices = Prices(of: island, seed: 7)
    prices.move()
    #expect(prices.quotes.map(\.price.text) == ["1247.25", "7.507"])
    #expect(prices.quotes.map(island.changeText(for:)) == ["-0.23%", "+0.09%"])
}

/// The page would show a wrong amount with the first two, and refuse to start with the others.
enum Fault: CaseIterable {
    case noDecimalSign, oneSignForGroupAndDecimal, decimalsBelowZero, nineDecimals, noOrderTypes
}

@Test(arguments: Fault.allCases, ["indonesia", "turkey", "a third version"])
func settingsThatThePageCannotUseGiveNoVersion(fault: Fault, word: String) throws {
    let version = try #require(LocalVersion.named(word) ?? island)
    #expect(copy(of: version, with: nil) != nil, "without the fault, nothing else is wrong")
    #expect(copy(of: version, with: fault) == nil)
}

private func copy(of version: LocalVersion, with fault: Fault?) -> LocalVersion? {
    var (decimal, decimals, orderTypes) = (version.format.decimal, version.format.decimals, version.orderTypes)
    switch fault {
    case .noDecimalSign: decimal = ""
    case .oneSignForGroupAndDecimal: decimal = version.format.group
    case .decimalsBelowZero: decimals = -1
    case .nineDecimals: decimals = 9
    case .noOrderTypes: orderTypes = []
    case nil: break
    }
    let format = AmountFormat(
        sign: version.format.sign, group: version.format.group, decimal: decimal, decimals: decimals
    )
    // The price fits all these decimals, so it can't be the reason.
    return LocalVersion(
        languages: version.languages, currency: version.currency, format: format, percentSign: version.percentSign,
        orderTypes: orderTypes, notices: version.notices, coins: [Coin("KOI", name: "Koi", startPrice: "10")]
    )
}
