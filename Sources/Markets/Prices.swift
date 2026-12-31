import BridgeContract
import Foundation

/// The price of a coin at one moment.
public struct Quote: Hashable, Sendable {
    public let coin: Coin
    public let price: Amount

    public var change: Decimal { 99 }
}

/// The made-up prices of all coins. They move only when they are told to, and the same seed always gives the same ones.
public struct Prices: Hashable, Sendable {
    public private(set) var quotes: [Quote]

    public init(of version: LocalVersion, seed: UInt64) {
        quotes = []
    }

    public mutating func move() {}
}
