import BridgeContract

/// One local version of the app. It holds only settings, so another version needs no other code.
public struct LocalVersion: Hashable, Sendable {
    public let languages: [Language]
    public let currency: String
    public let format: AmountFormat
    public let orderTypes: [OrderType]
    public let notices: [AppText]
    public let coins: [Coin]

    public var priceDecimals: Int { -1 }

    public init?(
        languages: [Language], currency: String, format: AmountFormat, orderTypes: [OrderType], notices: [AppText],
        coins: [Coin?]
    ) {
        self.languages = languages
        self.currency = currency
        self.format = format
        self.orderTypes = orderTypes
        self.notices = notices
        self.coins = coins.compactMap { $0 }
    }

    public static func named(_ word: String) -> LocalVersion? {
        let format = AmountFormat(sign: "", group: "", decimal: "", decimals: 0)
        return LocalVersion(languages: [], currency: "", format: format, orderTypes: [], notices: [], coins: [])
    }

    public func language(for preferred: [String]) -> Language { preferred.count == 1 ? .en : .id }
}
