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
    public var json: JSON {
        switch self {
        case .session(let session):
            Answer.accepted(session.fields)
        case .price(let symbol, let price):
            Answer.accepted(["symbol": .text(symbol.rawValue), "price": .text(price.text)])
        case .confirmed(let total):
            Answer.accepted(["result": .text("confirmed"), "total": .text(total.text)])
        case .cancelled:
            Answer.accepted(["result": .text("cancelled")])
        case .closed:
            Answer.accepted([:])
        case .refused(let error):
            .object(["v": .version, "ok": .bool(false), "error": .text(error.rawValue)])
        }
    }

    private static func accepted(_ body: [String: JSON]) -> JSON {
        .object(["v": .version, "ok": .bool(true), "body": .object(body)])
    }
}

extension Session {
    fileprivate var fields: [String: JSON] {
        [
            "language": .text(language.rawValue),
            "format": format.json,
            "orderTypes": .list(orderTypes.map { .text($0.rawValue) }),
            "price": .text(price.text),
        ]
    }
}
