import BridgeContract
import Foundation
import Testing

@testable import Markets

/// The expected prices come from a second program, written in Python with its own decimal numbers.
@Test(arguments: [
    ("indonesia", 1, ["10426", "1251125", "388585", "2093", "64040", "4982"]),
    ("indonesia", 1000, ["9322", "1172714", "382200", "2003", "62250", "5813"]),
    ("turkey", 1, ["26.74", "3207.88", "996.28", "5.38", "164.19", "12.77"]),
    ("turkey", 1000, ["23.88", "3006.81", "979.85", "5.14", "159.6", "15.1"]),
])
func theSamePricesComeFromTheSameSeed(word: String, steps: Int, expected: [String]) throws {
    let prices = try moved(word, seed: 7, steps: steps)
    #expect(prices.quotes.map(\.price.text) == expected)
    #expect(try moved(word, seed: 7, steps: steps) == prices)
    #expect(try moved(word, seed: 8, steps: steps).quotes != prices.quotes)
}

@Test func thePricesStartAsInTheSettings() throws {
    let turkey = try #require(LocalVersion.named("turkey"))
    let quotes = Prices(of: turkey, seed: 7).quotes
    #expect(quotes.map(\.coin) == turkey.coins)
    #expect(quotes.map(\.price) == turkey.coins.map(\.startPrice))
    #expect(quotes.map(\.change) == Array(repeating: 0, count: 6))
}

@Test func theChangeIsCountedFromTheStart() throws {
    let expected = ["-10.79", "-6.18", "-1.37", "-4.62", "-3.04", "16.84"].map { Decimal(string: $0) }
    #expect(try moved("indonesia", seed: 7, steps: 1000).quotes.map(\.change) == expected)
}

@Test(arguments: [("801", "0.13"), ("799", "-0.13"), ("800", "0"), ("1600", "100"), ("400", "-50"), ("803", "0.38")])
func aChangeIsRoundedAwayFromZero(price: String, expected: String) throws {
    let coin = try #require(Coin("KOI", name: "Koi", startPrice: "800"))
    let quote = Quote(coin: coin, price: try #require(Amount(price)))
    #expect(quote.change == Decimal(string: expected))
}

/// Without limits, this price would rise to 40270 with seed 5 and fall to 4604 with seed 6.
@Test(arguments: [5, 6] as [UInt64])
func aPriceStaysBetweenHalfAndDoubleOfItsStart(seed: UInt64) throws {
    let version = try #require(oneCoin(decimals: 0, startPrice: "10450"))
    var prices = Prices(of: version, seed: seed)
    var seen: Set<Decimal> = []
    for _ in 0..<60_000 {
        prices.move()
        seen.formUnion(prices.quotes.map(\.price.value))
    }
    #expect(try #require(seen.min()) >= 5225, "seed \(seed)")
    #expect(try #require(seen.max()) <= 20900, "seed \(seed)")
    #expect(seen.count > 1000, "seed \(seed)")
}

@Test(arguments: [
    (2, "0.01"), (2, "0.03"), (0, "1"), (0, "999999999999"), (2, "999999999999.99"), (8, "999999999999.99999999"),
    (8, "0.00000001"),
])
func aPriceNeverGetsToZeroAndNeverLeavesTheRangeOfAnAmount(decimals: Int, startPrice: String) throws {
    let version = try #require(oneCoin(decimals: decimals, startPrice: startPrice))
    for seed in UInt64(1)...3 {
        var prices = Prices(of: version, seed: seed)
        for _ in 0..<1000 {
            prices.move()
            let price = try #require(prices.quotes.first).price
            #expect(price.value > 0, "seed \(seed)")
            #expect(price.value < 1_000_000_000_000, "seed \(seed)")
            #expect(decimalsOf(price) <= decimals, "seed \(seed)")
        }
    }
}

@Test(arguments: [("indonesia", 0), ("turkey", 2)])
func aPriceHasAtMostTheDecimalsOfItsVersion(word: String, decimals: Int) throws {
    var prices = try moved(word, seed: 11, steps: 0)
    var most = 0
    for _ in 0..<1000 {
        prices.move()
        most = max(most, prices.quotes.map { decimalsOf($0.price) }.max() ?? 99)
    }
    #expect(most == decimals)
}

private func moved(_ word: String, seed: UInt64, steps: Int) throws -> Prices {
    var prices = Prices(of: try #require(LocalVersion.named(word)), seed: seed)
    for _ in 0..<steps { prices.move() }
    return prices
}

private func oneCoin(decimals: Int, startPrice: String) -> LocalVersion? {
    LocalVersion(
        languages: [.en], currency: "XTS",
        format: AmountFormat(sign: "", group: "", decimal: ".", decimals: decimals),
        orderTypes: [.market], notices: [], coins: [Coin("KOI", name: "Koi", startPrice: startPrice)]
    )
}

private func decimalsOf(_ amount: Amount) -> Int {
    let parts = amount.text.split(separator: ".")
    return parts.count > 1 ? parts[1].count : 0
}
