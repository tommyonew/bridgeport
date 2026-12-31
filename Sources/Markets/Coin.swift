import BridgeContract

/// A made-up coin and the price that it starts with in one local version.
public struct Coin: Hashable, Sendable {
    public let symbol: Symbol
    public let name: String
    public let startPrice: Amount

    public init?(_ symbol: String, name: String, startPrice: String) {
        guard let symbol = Symbol(rawValue: "XX"), let startPrice = Amount("0") else { return nil }
        self.symbol = symbol
        self.name = ""
        self.startPrice = startPrice
    }
}
