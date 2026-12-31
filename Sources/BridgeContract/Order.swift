/// An order as the page asks for it. Nobody has confirmed it yet.
public struct Order: Hashable, Sendable {
    public let id: OrderID
    public let symbol: Symbol
    public let side: Side
    public let quantity: Amount
    /// Only a limit order has one. So a market order with a limit price can't exist.
    public let limitPrice: Amount?

    public var type: OrderType { limitPrice == nil ? .market : .limit }

    public init(id: OrderID, symbol: Symbol, side: Side, quantity: Amount, limitPrice: Amount?) {
        self.id = id
        self.symbol = symbol
        self.side = side
        self.quantity = quantity
        self.limitPrice = limitPrice
    }
}
