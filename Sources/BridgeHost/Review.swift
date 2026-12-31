import BridgeContract

/// What the native sheet shows. Nothing in it changes while the sheet is open.
public struct Review: Hashable, Sendable {
    /// Two sheets are never the same review, also when they show the same order.
    let number: Int
    /// Checked by the app, field by field.
    public let order: Order
    /// The price of the app at the moment of the review, or the limit price.
    public let price: Amount
    public let total: Amount
}
