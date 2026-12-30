/// What the app answers to a request.
public enum Answer: Hashable, Sendable {
    case session(Session)
    case price(Symbol, Amount)
    case confirmed(total: Amount)
    case cancelled
    case closed
    case refused(BridgeError)
}

/// What the page needs to know before it can show its form.
public struct Session: Hashable, Sendable {
    public let language: Language
    public let format: AmountFormat
    public let orderTypes: [OrderType]
    public let price: Amount

    public init(language: Language, format: AmountFormat, orderTypes: [OrderType], price: Amount) {
        self.language = language
        self.format = format
        self.orderTypes = orderTypes
        self.price = price
    }
}

extension Answer {
    public var json: JSON { .null }
}
