import BridgeContract

/// One local version of the app. It holds only settings, so another version needs no other code.
public struct LocalVersion: Hashable, Sendable {
    public let languages: [Language]
    public let currency: String
    public let format: AmountFormat
    public let percentSign: PercentSign
    public let orderTypes: [OrderType]
    /// What the sheet says before an order, from top to bottom.
    public let notices: [AppText]
    /// In the order of the list.
    public let coins: [Coin]

    /// The page learns this number only from the format. A second one could differ from it.
    public var priceDecimals: Int { format.decimals }

    /// Nil when the settings don't fit together, or when a coin is nil because it was written wrongly.
    public init?(
        languages: [Language], currency: String, format: AmountFormat, percentSign: PercentSign,
        orderTypes: [OrderType], notices: [AppText], coins: [Coin?]
    ) {
        let written = coins.compactMap { $0 }
        guard !coins.isEmpty, written.count == coins.count, Set(written.map(\.symbol)).count == coins.count,
            !orderTypes.isEmpty, format.fitsThePage,
            written.map(\.startPrice.value).allSatisfy({ $0.rounded(to: format.decimals) == $0 })
        else { return nil }
        self.languages = languages
        self.currency = currency
        self.format = format
        self.percentSign = percentSign
        self.orderTypes = orderTypes
        self.notices = notices
        self.coins = written
    }

    /// `preferred` are the languages of the phone as in `Locale.preferredLanguages`, for example `id-ID`. The first
    /// one that this version has is taken, because iOS chooses the language of its own texts in the same way.
    public func language(for preferred: [String]) -> Language {
        let codes = preferred.map { String($0.prefix { $0 != "-" }) }
        return codes.compactMap(Language.init).first(where: languages.contains) ?? .en
    }
}

extension AmountFormat {
    /// Without a sign of its own for the decimals, the page shows a wrong amount. It refuses more than 8 decimals.
    fileprivate var fitsThePage: Bool {
        !decimal.isEmpty && decimal != group && (0...8).contains(decimals)
    }
}
