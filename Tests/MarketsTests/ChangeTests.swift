import BridgeContract
import Foundation
import Testing

@testable import Markets

@Test func theChangeIsCountedFromTheStart() throws {
    var prices = Prices(of: try #require(LocalVersion.named("indonesia")), seed: 7)
    for _ in 0..<1000 { prices.move() }
    let expected = ["-10.79", "-6.18", "-1.37", "-4.62", "-3.04", "16.84"].map { Decimal(string: $0) }
    #expect(prices.quotes.map(\.change) == expected)
}

@Test(arguments: [("801", "0.13"), ("799", "-0.13"), ("800", "0"), ("1600", "100"), ("400", "-50"), ("803", "0.38")])
func aChangeIsRoundedAwayFromZero(price: String, expected: String) throws {
    #expect(try quote(from: "800", to: price).change == Decimal(string: expected))
}

/// As binary fractions, these changes lie a little nearer to zero than the half.
@Test(arguments: [
    ("3.2", "3.78", "18.13"), ("80", "47.7", "-40.38"), ("80", "42.7", "-46.63"), ("640", "381.6", "-40.38"),
])
func aChangeIsNeverABinaryFraction(start: String, price: String, expected: String) throws {
    #expect(try quote(from: start, to: price).change == Decimal(string: expected))
}

private func quote(from start: String, to price: String) throws -> Quote {
    let coin = try #require(Coin("KOI", name: "Koi", startPrice: start))
    return Quote(coin: coin, price: try #require(Amount(price)))
}
