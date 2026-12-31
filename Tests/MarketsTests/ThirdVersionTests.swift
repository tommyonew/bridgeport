import BridgeContract
import Foundation
import Testing

@testable import Markets

/// Everything that a third version needs. If it ever takes more than this, the difference is in the wrong place.
let island = LocalVersion(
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
