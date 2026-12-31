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

@Test(arguments: [
    ("800", "810", "+1,25%", "+%1,25"), ("800", "790", "-1,25%", "-%1,25"), ("800", "804", "+0,50%", "+%0,50"),
    ("800", "792", "-1,00%", "-%1,00"), ("800", "1600", "+100,00%", "+%100,00"), ("800", "400", "-50,00%", "-%50,00"),
    ("3.2", "3.78", "+18,13%", "+%18,13"), ("800", "800.04", "+0,01%", "+%0,01"),
    ("800", "800", "0,00%", "%0,00"), ("800", "800.03", "0,00%", "%0,00"), ("800", "799.97", "0,00%", "%0,00"),
])
func eachVersionWritesAChangeInItsOwnWay(start: String, price: String, indonesia: String, turkey: String) throws {
    let quote = try quote(from: start, to: price)
    #expect(try #require(LocalVersion.named("indonesia")).changeText(for: quote) == indonesia)
    #expect(try #require(LocalVersion.named("turkey")).changeText(for: quote) == turkey)
}

@Test(arguments: [
    ("810", "1,25%", "%1,25"), ("790", "1,25%", "%1,25"), ("1600", "100,00%", "%100,00"), ("800", "0,00%", "%0,00"),
])
func aChangeCanBeWrittenWithoutItsSign(price: String, indonesia: String, turkey: String) throws {
    let quote = try quote(from: "800", to: price)
    #expect(try #require(LocalVersion.named("indonesia")).changeWithoutSign(for: quote) == indonesia)
    #expect(try #require(LocalVersion.named("turkey")).changeWithoutSign(for: quote) == turkey)
}

private func quote(from start: String, to price: String) throws -> Quote {
    let coin = try #require(Coin("KOI", name: "Koi", startPrice: start))
    return Quote(coin: coin, price: try #require(Amount(price)))
}
