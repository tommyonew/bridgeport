/// What the page may ask for.
public enum Request: Hashable, Sendable {
    case sessionStart(Symbol)
    case priceRead(Symbol)
    case orderReview(Order)
    case pageClose

    public enum Name: String, CaseIterable, Sendable {
        case sessionStart = "session.start"
        case priceRead = "price.read"
        case orderReview = "order.review"
        case pageClose = "page.close"
    }
}

extension Request {
    public init(_ message: JSON) throws(BridgeError) {
        throw .notAllowed
    }
}
