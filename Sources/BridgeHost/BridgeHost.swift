import BridgeContract

/// The rules of the bridge. It says what to do and does nothing itself, so each rule can be tested without a web view.
public struct BridgeHost: Sendable {
    /// The orders that a person has confirmed, as they stood on the sheet.
    public private(set) var orders: [OrderID: Review] = [:]

    private var visitsStarted = 0

    public init() {}

    /// Each load of the page is a new visit.
    public mutating func startVisit() -> [Action] {
        visitsStarted += 1
        return [.startVisit(Visit(number: visitsStarted))]
    }

    /// The message comes unread, as WebKit hands it over. The message of a stranger stays unread.
    public mutating func receive(
        _ message: Any, from sender: Sender, in visit: Visit, market: MarketSnapshot
    ) -> [Action] {
        guard sender == .page else { return [.answer(.refused(.notAllowed))] }
        do throws(BridgeError) {
            return try answer(Request(JSON(message)), market)
        } catch {
            return [.answer(.refused(error))]
        }
    }

    /// The person tapped “Confirm” on this sheet.
    public mutating func confirm(_ review: Review) -> [Action] {
        orders[review.order.id] = review
        return [.answer(.confirmed(total: review.total))]
    }

    /// The person tapped “Cancel” or swiped the sheet down.
    public mutating func cancel(_ review: Review) -> [Action] {
        [.answer(.cancelled)]
    }

    private mutating func answer(_ request: Request, _ market: MarketSnapshot) throws(BridgeError) -> [Action] {
        switch request {
        case .sessionStart(let symbol):
            [.answer(.session(try market.session(for: symbol)))]
        case .priceRead(let symbol):
            [.answer(.price(symbol, try market.price(of: symbol)))]
        case .orderReview(let order):
            [.openSheet(try review(order, market))]
        case .pageClose:
            []
        }
    }

    private mutating func review(_ order: Order, _ market: MarketSnapshot) throws(BridgeError) -> Review {
        let (price, total) = try market.priceAndTotal(of: order)
        guard market.orderTypes.contains(order.type) else { throw .notAvailable }
        return Review(number: 1, order: order, price: price, total: total)
    }
}
