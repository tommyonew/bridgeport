import Foundation

/// The short name of a coin: 2 to 6 capital letters.
public struct Symbol: RawRepresentable, Hashable, Sendable {
    public let rawValue: String

    public init?(rawValue: String) {
        return nil
    }
}

/// The number that the page gives to an order. The same number never leads to a second order.
public struct OrderID: Hashable, Sendable {
    /// Not the text, because a UUID in capital letters is still the same number.
    public let uuid: UUID

    public init?(_ text: String) {
        return nil
    }
}

public enum Side: String, CaseIterable, Sendable {
    case buy, sell
}

public enum OrderType: String, CaseIterable, Sendable {
    case market, limit
}
