import BridgeContract
import Foundation
import Markets
import Testing

@Test func turkeyOffersOnlyLimitOrders() throws {
    #expect(try #require(LocalVersion.named("turkey")).orderTypes == [.limit])
    #expect(try #require(LocalVersion.named("indonesia")).orderTypes == [.market, .limit])
}

@Test func eachVersionShowsItsOwnFormat() throws {
    let indonesia = try #require(LocalVersion.named("indonesia"))
    #expect(indonesia.format.text(for: try #require(Amount("1250000"))) == "Rp1.250.000")
    #expect(indonesia.currency == "IDR")
    #expect(indonesia.priceDecimals == 0)
    let turkey = try #require(LocalVersion.named("turkey"))
    #expect(turkey.format.text(for: try #require(Amount("1250.5"))) == "₺1.250,50")
    #expect(turkey.currency == "TRY")
    #expect(turkey.priceDecimals == 2)
}

@Test func eachVersionHasItsOwnNotices() throws {
    let indonesia = try #require(LocalVersion.named("indonesia"))
    #expect(indonesia.notices.map { $0.written(in: .en) } == ["Prices can fall as well as rise."])
    let turkey = try #require(LocalVersion.named("turkey"))
    let both = ["Prices can fall as well as rise.", "This is not investment advice."]
    #expect(turkey.notices.map { $0.written(in: .en) } == both)
}

@Test(arguments: ["", "Indonesia", "TURKEY", "turkey ", "id", "tr", "atlantis"])
func anUnknownWordGivesNoVersion(word: String) {
    #expect(LocalVersion.named(word) == nil)
}

@Test(arguments: ["indonesia", "turkey"])
func eachVersionHasSixCoinsWithKoiAmongThem(word: String) throws {
    let coins = try #require(LocalVersion.named(word)).coins
    #expect(Set(coins.map(\.symbol)).count == 6)
    #expect(coins.count == 6)
    #expect(coins.allSatisfy { !$0.name.isEmpty })
    #expect(coins.contains { $0.symbol.rawValue == "KOI" })
}

@Test(arguments: [
    ("indonesia", ["10450", "1250000", "387500", "2100", "64200", "4975"]),
    ("turkey", ["26.8", "3205", "993.5", "5.4", "164.6", "12.75"]),
])
func eachCoinHasItsOwnNameAndStartPrice(word: String, startPrices: [String]) throws {
    let coins = try #require(LocalVersion.named(word)).coins
    #expect(coins.map(\.symbol.rawValue) == ["KOI", "TEAPOT", "MITTEN", "GRAVEL", "DRZL", "SPOON"])
    #expect(coins.map(\.name) == ["Koi", "Teapot", "Mitten", "Gravel", "Drizzle", "Spoon"])
    #expect(coins.map(\.startPrice.text) == startPrices)
}

@Test(arguments: [
    ("indonesia", ["id-ID"], Language.id), ("indonesia", ["id"], .id), ("indonesia", ["en-GB", "id-ID"], .en),
    ("turkey", ["tr-TR"], .tr), ("turkey", ["de-DE", "tr-TR", "en-US"], .tr),
])
func theLanguageFollowsThePhone(word: String, phone: [String], expected: Language) throws {
    #expect(try #require(LocalVersion.named(word)).language(for: phone) == expected)
}

@Test(arguments: [
    ("indonesia", ["tr-TR"]), ("turkey", ["id-ID"]), ("indonesia", ["de-DE", "zh-Hans-CN"]), ("turkey", []),
    ("turkey", ["", "-", "trv-TW"]),
])
func aLanguageThatTheVersionDoesNotHaveBecomesEnglish(word: String, phone: [String]) throws {
    #expect(try #require(LocalVersion.named(word)).language(for: phone) == .en)
}

@Test func settingsThatDoNotFitTogetherGiveNoVersion() {
    let koi = Coin("KOI", name: "Koi", startPrice: "1.25")
    #expect(version(decimals: 2, coins: [koi]) != nil)
    #expect(version(decimals: 1, coins: [koi]) == nil, "the price has more decimals than the version")
    #expect(version(decimals: 9, coins: [koi]) == nil, "the page refuses such a format")
    #expect(version(decimals: -1, coins: [Coin("KOI", name: "Koi", startPrice: "10")]) == nil)
    #expect(version(decimals: 2, coins: [koi, koi]) == nil, "the same coin twice")
    #expect(version(decimals: 2, coins: [koi, nil]) == nil, "a coin that was written wrongly")
    #expect(version(decimals: 2, coins: []) == nil)
    #expect(version(decimals: 2, orderTypes: [], coins: [koi]) == nil)
}

@Test(arguments: [("koi", "10"), ("K", "10"), ("KOI", "0"), ("KOI", "0.0"), ("KOI", "-1"), ("KOI", "1,5")])
func aCoinThatDoesNotFitIntoAMessageIsNoCoin(symbol: String, startPrice: String) {
    #expect(Coin(symbol, name: "Koi", startPrice: startPrice) == nil)
}

private func version(decimals: Int, orderTypes: [OrderType] = [.market], coins: [Coin?]) -> LocalVersion? {
    let format = AmountFormat(sign: "", group: "", decimal: ".", decimals: decimals)
    return LocalVersion(
        languages: [.en], currency: "XTS", format: format, percentSign: .afterTheNumber, orderTypes: orderTypes,
        notices: [], coins: coins
    )
}
