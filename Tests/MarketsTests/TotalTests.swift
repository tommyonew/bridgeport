import BridgeContract
import Foundation
import Markets
import Testing

@Test func theExampleOfTheSpecGivesItsTotal() throws {
    let indonesia = try #require(LocalVersion.named("indonesia"))
    let koi = try #require(indonesia.coins.first { $0.symbol.rawValue == "KOI" })
    #expect(koi.startPrice.text == "10450")
    let total = indonesia.total(price: koi.startPrice, quantity: try #require(Amount("1.5")))
    let expected = try #require(Amount("15675"))
    #expect(total == .amount(expected))
    #expect(indonesia.format.text(for: expected) == "Rp15.675")
}

/// Rounding to the nearest even digit would give 2, 10450, 0.12 and 0.00 instead.
@Test(arguments: [
    ("indonesia", "1", "2.5", "3"), ("indonesia", "20901", "0.5", "10451"), ("indonesia", "1", "0.5", "1"),
    ("indonesia", "1", "2.49999999", "2"), ("turkey", "1.25", "0.1", "0.13"), ("turkey", "0.01", "0.5", "0.01"),
    ("turkey", "1.24", "0.1", "0.12"), ("turkey", "26.8", "1.5", "40.2"),
])
func aTotalIsRoundedAwayFromZero(word: String, price: String, quantity: String, expected: String) throws {
    let total = try total(word, price, quantity)
    #expect(total == .amount(try #require(Amount(expected))))
}

/// As binary fractions, these products lie a little below the half, and the total would be one step too low.
@Test(arguments: [
    ("indonesia", "10450", "0.35", "3658"), ("indonesia", "4975", "0.82", "4080"),
    ("indonesia", "1450", "0.29", "421"), ("turkey", "0.07", "1.5", "0.11"), ("turkey", "4.05", "1.5", "6.08"),
    ("turkey", "28.15", "1.5", "42.23"), ("turkey", "3205", "0.071", "227.56"),
])
func aTotalIsNeverABinaryFraction(word: String, price: String, quantity: String, expected: String) throws {
    let total = try total(word, price, quantity)
    #expect(total == .amount(try #require(Amount(expected))))
}

@Test(arguments: [
    ("indonesia", "8", "124999999999.9", "999999999999"),
    ("turkey", "999999999999.99", "1", "999999999999.99"),
    ("turkey", "0.01", "999999999999.99999999", "10000000000"),
])
func theLargestTotalsStillFit(word: String, price: String, quantity: String, expected: String) throws {
    let total = try total(word, price, quantity)
    #expect(total == .amount(try #require(Amount(expected))))
}

@Test(arguments: [
    ("indonesia", "999999999999", "1.5"), ("indonesia", "8", "124999999999.95"),
    ("turkey", "999999999999.99", "999999999999.99999999"), ("turkey", "1000000", "1000000"),
])
func aTotalWithThirteenDigitsIsTooLarge(word: String, price: String, quantity: String) throws {
    #expect(try total(word, price, quantity) == .tooLarge)
}

@Test(arguments: [
    ("indonesia", "10450", "0.00004"), ("indonesia", "1", "0.49999999"), ("turkey", "0.01", "0.49999999"),
    ("turkey", "26.8", "0"),
])
func aTotalThatRoundsToZeroIsNoAmount(word: String, price: String, quantity: String) throws {
    #expect(try total(word, price, quantity) == .zero)
}

private func total(_ word: String, _ price: String, _ quantity: String) throws -> Total {
    let version = try #require(LocalVersion.named(word))
    return version.total(price: try #require(Amount(price)), quantity: try #require(Amount(quantity)))
}
