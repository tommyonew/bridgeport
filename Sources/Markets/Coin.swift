import BridgeContract

/// A made-up coin and the price that it starts with in one local version.
public struct Coin: Hashable, Sendable {
    public let symbol: Symbol
    public let name: String
    public let startPrice: Amount

    /// Nil when the symbol or the price doesn't fit into a message, the name is blank, or the price is zero.
    public init?(_ symbol: String, name: String, startPrice: String) {
        guard let symbol = Symbol(rawValue: symbol), !name.isBlank, let startPrice = Amount(startPrice),
            startPrice.value > 0
        else { return nil }
        self.symbol = symbol
        self.name = name
        self.startPrice = startPrice
    }
}
