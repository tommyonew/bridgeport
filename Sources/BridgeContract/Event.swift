/// What the app tells the page without being asked.
public enum Event: Hashable, Sendable {
    case priceChanged(Symbol, Amount)
    case appActive(Bool)

    public enum Name: String, CaseIterable, Sendable {
        case priceChanged = "price.changed"
        case appActive = "app.active"
    }
}

extension Event {
    public var json: JSON {
        switch self {
        case .priceChanged(let symbol, let price):
            Event.message(.priceChanged, ["symbol": .text(symbol.rawValue), "price": .text(price.text)])
        case .appActive(let active):
            Event.message(.appActive, ["active": .bool(active)])
        }
    }

    private static func message(_ name: Name, _ body: [String: JSON]) -> JSON {
        .object(["v": .version, "name": .text(name.rawValue), "body": .object(body)])
    }
}
