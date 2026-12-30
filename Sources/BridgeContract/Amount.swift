import Foundation

/// An amount of money or of coins, never below zero. In a message it is text, so no digit is lost on the way.
public struct Amount: Hashable, Sendable {
    public let value: Decimal

    public init?(_ text: String) {
        return nil
    }

    /// Nil when the value doesn't fit into a message.
    public init?(_ value: Decimal) {
        return nil
    }

    init?(_ json: JSON) {
        return nil
    }

    /// The amount as it stands in a message.
    public var text: String { "" }
}
