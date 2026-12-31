import BridgeContract
import Testing

@testable import Markets
@testable import TradeFeature

/// Compared with prices of their own, which move by the same seed.
@Test func theListChangesOnlyTheRowsThatMoved() throws {
    let version = try #require(LocalVersion.named("turkey"))
    let wording = Wording(version, phone: ["tr-TR"])
    var prices = Prices(of: version, seed: 7)
    var rowsThatStayed = 0
    var rowsThatMoved = 0
    for _ in 1...50 {
        let old = prices.quotes
        prices.move()
        let moved = zip(old, prices.quotes).filter { $0.price != $1.price }.map(\.0.coin.symbol)
        #expect(PriceList(prices.quotes, wording).changes(since: PriceList(old, wording)) == moved)
        rowsThatMoved += moved.count
        rowsThatStayed += old.count - moved.count
    }
    #expect(rowsThatMoved > 100)
    #expect(rowsThatStayed > 5, "otherwise this test proves nothing")
}

/// 10 rupiahs are less than a hundredth of a percent here.
@Test func aRowChangesAlsoWhenOnlyItsPriceLooksDifferent() throws {
    let coin = try #require(Coin("TEAPOT", name: "Teapot", startPrice: "1250000"))
    let lists = try ["1250000", "1250010"].map { price in
        PriceList([Quote(coin: coin, price: try #require(Amount(price)))], try wording("indonesia", ["id-ID"]))
    }
    #expect(lists.map(\.rows.first?.change) == ["0,00%", "0,00%"])
    #expect(lists[1].changes(since: lists[0]) == [coin.symbol])
}

@Test func aRowShowsTheCoinItsPriceAndItsChange() throws {
    let rows = PriceList(try quotes("indonesia"), try wording("indonesia", ["id-ID"])).rows
    #expect(rows.map(\.name) == ["Koi", "Teapot", "Mitten", "Gravel", "Drizzle", "Spoon"])
    #expect(rows.map(\.symbol.rawValue) == ["KOI", "TEAPOT", "MITTEN", "GRAVEL", "DRZL", "SPOON"])
    #expect(rows.map(\.price) == ["Rp10.450", "Rp1.250.000", "Rp387.500", "Rp2.100", "Rp64.200", "Rp4.975"])
    #expect(rows.map(\.change) == Array(repeating: "0,00%", count: 6))
}

@Test(arguments: [
    ("indonesia", "id-ID", "Harga Rp10.450, Perubahan 0,00%"), ("turkey", "tr-TR", "Fiyat ₺26,80, Değişim %0,00"),
    ("turkey", "en-GB", "Price ₺26,80, Change %0,00"),
])
func aRowIsSpokenAsOneThing(word: String, phone: String, spoken: String) throws {
    let row = try #require(PriceList(try quotes(word), try wording(word, [phone])).rows.first)
    #expect(row.spokenName == "Koi, KOI")
    #expect(row.spokenPrice == spoken)
}

/// The Turkish voices say nothing for the minus before a percent sign, so a fall would sound like a rise.
@Test(arguments: [
    ("indonesia", "id-ID", ["Harga Rp10.426, Turun 0,23%", "Harga Rp1.251.125, Naik 0,09%"]),
    ("turkey", "tr-TR", ["Fiyat ₺26,74, Düşüş %0,22", "Fiyat ₺3.207,88, Yükseliş %0,09"]),
    ("turkey", "en-GB", ["Price ₺26,74, Down %0,22", "Price ₺3.207,88, Up %0,09"]),
])
func aRiseAndAFallAreSpokenAsWords(word: String, phone: String, spoken: [String]) throws {
    var prices = Prices(of: try #require(LocalVersion.named(word)), seed: 7)
    prices.move()
    let rows = PriceList(prices.quotes, try wording(word, [phone])).rows
    #expect(rows.prefix(2).map(\.spokenPrice) == spoken)
    #expect(rows.prefix(2).map { $0.change.first } == ["-", "+"], "what is seen keeps its sign")
}

@Test(arguments: [
    ("indonesia", ["id-ID", "en-GB"], "Daftar harga"), ("indonesia", ["fr-FR", "en-GB"], "Prices"),
    ("indonesia", ["tr-TR"], "Prices"), ("turkey", ["tr-TR"], "Fiyatlar"), ("turkey", ["id-ID"], "Prices"),
])
func theLanguageFollowsThePhone(word: String, phone: [String], title: String) throws {
    #expect(try wording(word, phone)(.prices) == title)
}

private func quotes(_ word: String) throws -> [Quote] {
    Prices(of: try #require(LocalVersion.named(word)), seed: 7).quotes
}

private func wording(_ word: String, _ phone: [String]) throws -> Wording {
    Wording(try #require(LocalVersion.named(word)), phone: phone)
}
