import BridgeContract

extension LocalVersion {
    /// The settings for the word that a target of the app holds. An unknown word gives nothing, never a guess.
    public static func named(_ word: String) -> LocalVersion? {
        switch word {
        case "indonesia": indonesia
        case "turkey": turkey
        default: nil
        }
    }

    private static let indonesia = LocalVersion(
        languages: [.id, .en],
        currency: "IDR",
        format: AmountFormat(sign: "Rp", group: ".", decimal: ",", decimals: 0),
        percentSign: .afterTheNumber,
        orderTypes: [.market, .limit],
        notices: [.priceRisk],
        coins: [
            Coin("KOI", name: "Koi", startPrice: "10450"),
            Coin("TEAPOT", name: "Teapot", startPrice: "1250000"),
            Coin("MITTEN", name: "Mitten", startPrice: "387500"),
            Coin("GRAVEL", name: "Gravel", startPrice: "2100"),
            Coin("DRZL", name: "Drizzle", startPrice: "64200"),
            Coin("SPOON", name: "Spoon", startPrice: "4975"),
        ]
    )

    private static let turkey = LocalVersion(
        languages: [.tr, .en],
        currency: "TRY",
        format: AmountFormat(sign: "₺", group: ".", decimal: ",", decimals: 2),
        percentSign: .beforeTheNumber,
        orderTypes: [.limit],
        notices: [.priceRisk, .noAdvice],
        coins: [
            Coin("KOI", name: "Koi", startPrice: "26.8"),
            Coin("TEAPOT", name: "Teapot", startPrice: "3205"),
            Coin("MITTEN", name: "Mitten", startPrice: "993.5"),
            Coin("GRAVEL", name: "Gravel", startPrice: "5.4"),
            Coin("DRZL", name: "Drizzle", startPrice: "164.6"),
            Coin("SPOON", name: "Spoon", startPrice: "12.75"),
        ]
    )
}
