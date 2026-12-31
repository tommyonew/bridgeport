import BridgeContract

extension LocalVersion {
    /// What an order costs. Nothing when it doesn't fit into a message, and 0 when it rounds to 0. Neither can be
    /// ordered.
    public func total(price: Amount, quantity: Amount) -> Amount? {
        Amount((price.value * quantity.value).rounded(to: priceDecimals))
    }
}
