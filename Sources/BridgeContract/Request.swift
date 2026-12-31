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
    /// The order of the checks is part of the contract: version, name, body.
    public init(_ message: JSON) throws(BridgeError) {
        guard case .object(let fields) = message, fields["v"] == JSON.version else { throw .badVersion }
        guard let name = fields["name"].flatMap(Name.init) else { throw .unknownMessage }
        guard fields.count == 3, case .object(let content)? = fields["body"] else { throw .badBody }
        self = try Request(name, Body(fields: content))
    }

    private init(_ name: Name, _ body: Body) throws(BridgeError) {
        switch name {
        case .sessionStart:
            try body.holdsOnly("symbol")
            self = .sessionStart(try body.read("symbol", Symbol.init))
        case .priceRead:
            try body.holdsOnly("symbol")
            self = .priceRead(try body.read("symbol", Symbol.init))
        case .orderReview:
            self = .orderReview(try Order(body))
        case .pageClose:
            try body.holdsOnly()
            self = .pageClose
        }
    }
}

extension Order {
    fileprivate init(_ body: Body) throws(BridgeError) {
        let type = try body.read("type", OrderType.init)
        let limitPrice: Amount?
        switch type {
        case .market:
            try body.holdsOnly("orderId", "symbol", "side", "type", "quantity")
            limitPrice = nil
        case .limit:
            try body.holdsOnly("orderId", "symbol", "side", "type", "quantity", "limitPrice")
            limitPrice = try body.readAboveZero("limitPrice")
        }
        self.init(
            id: try body.read("orderId", OrderID.init),
            symbol: try body.read("symbol", Symbol.init),
            side: try body.read("side", Side.init),
            quantity: try body.readAboveZero("quantity"),
            limitPrice: limitPrice
        )
    }
}

/// The fields of a request. Whatever doesn't fit is `bad_body`.
private struct Body {
    let fields: [String: JSON]

    func holdsOnly(_ names: String...) throws(BridgeError) {
        guard Set(fields.keys) == Set(names) else { throw .badBody }
    }

    func read<Value>(_ name: String, _ meaning: (JSON) -> Value?) throws(BridgeError) -> Value {
        guard let value = fields[name].flatMap(meaning) else { throw .badBody }
        return value
    }

    func readAboveZero(_ name: String) throws(BridgeError) -> Amount {
        let amount = try read(name, Amount.init)
        guard amount.value > 0 else { throw .badBody }
        return amount
    }
}
