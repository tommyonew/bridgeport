import BridgeContract

/// What the bridge has to know about the local version, at the moment of one message.
public struct MarketSnapshot: Sendable {
    let language: Language
    let format: AmountFormat
    let orderTypes: [OrderType]
    let prices: [Symbol: Amount]
    let total: Total

    /// Works out the total from quantity and price. Nil when it doesn't fit into a message.
    public typealias Total = @Sendable (_ quantity: Amount, _ price: Amount) -> Amount?

    /// - Parameters:
    ///   - format: Its number of decimals is also the most that a limit price may have.
    ///   - prices: A coin without a price doesn't exist.
    public init(
        language: Language, format: AmountFormat, orderTypes: [OrderType], prices: [Symbol: Amount],
        total: @escaping Total
    ) {
        self.language = language
        self.format = format
        self.orderTypes = orderTypes
        self.prices = prices
        self.total = total
    }
}

extension MarketSnapshot {
    func price(of symbol: Symbol) throws(BridgeError) -> Amount {
        guard let price = prices[symbol] else { throw .badBody }
        return price
    }

    func session(for symbol: Symbol) throws(BridgeError) -> Session {
        Session(language: language, format: format, orderTypes: orderTypes, price: try price(of: symbol))
    }
}
