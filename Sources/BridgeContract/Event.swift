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
    public var json: JSON { .null }
}
