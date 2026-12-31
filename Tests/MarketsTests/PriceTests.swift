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

/// The lowest and the highest price that the second program sees. Without the limits, the first price would rise to
/// 40270 and the second fall to 4604, and the third wouldn't fit into a message any more.
@Test(arguments: [
    ("10450", 5, "8706", "20900"), ("10450", 6, "5225", "14519"),
    ("999999999999", 1, "500000985819", "999997457422"),
] as [(String, UInt64, String, String)])
func aPriceStaysBetweenHalfAndDoubleOfItsStart(start: String, seed: UInt64, low: String, high: String) throws {
    var settings = Settings(of: try #require(LocalVersion.named("indonesia")))
    settings.coins = [Coin("KOI", name: "Koi", startPrice: start)]
    var prices = Prices(of: try #require(settings.version), seed: seed)
    var seen: Set<Decimal> = []
    for _ in 0..<60_000 {
        prices.move()
        seen.formUnion(prices.quotes.map(\.price.value))
    }
    #expect(seen.min() == Decimal(string: low), "seed \(seed)")
    #expect(seen.max() == Decimal(string: high), "seed \(seed)")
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

/// As a binary fraction, 1.005 lies a little below the half.
@Test(arguments: [
    ("1", 50, 2, "1.01"), ("3", 50, 2, "3.02"), ("500", 10, 0, "501"), ("100", -50, 0, "100"),
    ("26.8", -7, 2, "26.78"),
])
func aStepIsRoundedAwayFromZero(price: String, step: Int, decimals: Int, expected: String) throws {
    #expect(try #require(Amount(price)).moved(by: step, decimals: decimals) == Decimal(string: expected))
}

private func moved(_ word: String, seed: UInt64, steps: Int) throws -> Prices {
    var prices = Prices(of: try #require(LocalVersion.named(word)), seed: seed)
    for _ in 0..<steps { prices.move() }
    return prices
}

private func decimalsOf(_ amount: Amount) -> Int {
    let parts = amount.text.split(separator: ".")
    return parts.count > 1 ? parts[1].count : 0
}
