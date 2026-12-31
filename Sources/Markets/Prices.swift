import BridgeContract
import Foundation

/// The price of a coin at one moment.
public struct Quote: Hashable, Sendable {
    public let coin: Coin
    public fileprivate(set) var price: Amount

    /// Since the start, in percent and with at most two decimals: 1.25 or -0.4.
    public var change: Decimal {
        let start = coin.startPrice.value
        return ((price.value - start) * 100 / start).rounded(to: 2)
    }
}

/// The made-up prices of all coins. They move only when they are told to, and the same seed always gives the same ones.
public struct Prices: Hashable, Sendable {
    /// In the order of the list.
    public private(set) var quotes: [Quote]
    private let decimals: Int
    private var dice: Dice
    /// In hundredths of a percent, so half a percent.
    static let largestStep = 50

    public init(of version: LocalVersion, seed: UInt64) {
        quotes = version.coins.map { Quote(coin: $0, price: $0.startPrice) }
        decimals = version.priceDecimals
        dice = Dice(seed: seed)
    }

    /// Moves each price by up to half a percent and rounds it to the decimals of the version.
    public mutating func move() {
        for index in quotes.indices {
            quotes[index].price = price(after: quotes[index])
        }
    }

    /// A step that leads too far away is left out. So a price never gets to zero, and never runs away overnight.
    private mutating func price(after quote: Quote) -> Amount {
        let step = dice.roll(sides: 2 * UInt64(Prices.largestStep) + 1) - Prices.largestStep
        let value = quote.price.moved(by: step, decimals: decimals)
        let start = quote.coin.startPrice.value
        guard value >= start / 2, value <= start * 2 else { return quote.price }
        return Amount(value) ?? quote.price
    }
}

extension Amount {
    /// The value after a step in hundredths of a percent. It may not fit into a message any more.
    func moved(by step: Int, decimals: Int) -> Decimal {
        (value * Decimal(10_000 + step) / 10_000).rounded(to: decimals)
    }
}

/// The generator SplitMix64. `Int.random(in:using:)` isn't used, because iOS may change how it draws a number.
private struct Dice: Hashable, Sendable {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    /// From 0 to one less than `sides`.
    mutating func roll(sides: UInt64) -> Int {
        state &+= 0x9E37_79B9_7F4A_7C15
        var bits = state
        bits = (bits ^ (bits >> 30)) &* 0xBF58_476D_1CE4_E5B9
        bits = (bits ^ (bits >> 27)) &* 0x94D0_49BB_1331_11EB
        return Int((bits ^ (bits >> 31)) % sides)
    }
}
