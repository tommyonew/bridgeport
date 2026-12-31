import BridgeContract

/// What an order costs. Without an amount there is nothing that a person could confirm, so the order is refused.
public enum Total: Hashable, Sendable {
    case amount(Amount)
    /// More than 12 digits before the point, so it doesn't fit into a message.
    case tooLarge
    /// Less than half of the smallest amount that this version writes.
    case zero
}

extension LocalVersion {
    public func total(price: Amount, quantity: Amount) -> Total {
        .amount(price)
    }
}
