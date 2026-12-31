import BridgeContract

/// What the bridge has to know about the local version, at the moment of one message.
public struct MarketSnapshot: Sendable {
    let language: Language
    let format: AmountFormat
    let orderTypes: [OrderType]
    let prices: [Symbol: Amount]

    /// A coin without a price doesn't exist.
    public init(language: Language, format: AmountFormat, orderTypes: [OrderType], prices: [Symbol: Amount]) {
        self.language = language
        self.format = format
        self.orderTypes = orderTypes
        self.prices = prices
    }
}
