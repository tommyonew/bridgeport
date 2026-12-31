import BridgeContract

/// The rules of the bridge. It says what to do and does nothing itself, so each rule can be tested without a web view.
/// The app has exactly one of them, for all visits, and never a copy. A second one wouldn't know which orders were
/// confirmed, and would take the sheets of the first one for its own.
public struct BridgeHost: Sendable {
    /// How long a page may take until it has its session. The timer itself belongs to the web view.
    public static let timeToStart: Duration = .seconds(5)
    private static let timeBetweenCrashes: Duration = .seconds(30)

    /// The orders that a person has confirmed, as they stood on the sheet.
    public private(set) var orders: [OrderID: Review] = [:]

    private var page: Page?
    private var visitsStarted = 0
    private var reviewsOpened = 0
    /// Counts for all visits. The next form would probably meet the same trouble.
    private var lastCrash: Duration?

    /// Everything that ends with its visit. It is replaced as a whole, so nothing in it can outlive the page.
    private struct Page {
        let visit: Visit
        var hasSession = false
        var openReview: Review?
    }

    public init() {}

    /// The page is to be loaded: for the first time, once more after “Try again”, or because it loads itself again.
    public mutating func startVisit() -> [Action] {
        let ending = endVisit()
        visitsStarted += 1
        let visit = Visit(number: visitsStarted)
        page = Page(visit: visit)
        return ending + [.startVisit(visit)]
    }

    /// The person has left the page.
    public mutating func endVisit() -> [Action] {
        let sheetIsOpen = page?.openReview != nil
        page = nil
        return sheetIsOpen ? [.closeSheet] : []
    }

    /// To be called when `timeToStart` has passed since this visit started.
    public mutating func timeToStartIsOver(in visit: Visit) -> [Action] {
        guard let page, page.visit == visit, !page.hasSession else { return [] }
        return endVisit() + [.endVisit(.failed)]
    }

    /// - Parameter time: From any fixed point, on a clock that nobody can set, such as `ContinuousClock`.
    public mutating func webProcessEnded(in visit: Visit, at time: Duration) -> [Action] {
        guard page?.visit == visit else { return [] }
        let previous = lastCrash
        lastCrash = time
        if let previous, time - previous <= BridgeHost.timeBetweenCrashes {
            return endVisit() + [.endVisit(.failed)]
        }
        return startVisit()
    }

    /// The message comes unread, as WebKit hands it over. The message of a stranger stays unread.
    /// An empty list means that the page of this message is gone: nobody waits for an answer, so its reply is let go.
    public mutating func receive(
        _ message: Any, from sender: Sender, in visit: Visit, market: MarketSnapshot
    ) -> [Action] {
        guard sender == .page else { return [.answer(.refused(.notAllowed))] }
        guard page?.visit == visit else { return [] }
        do throws(BridgeError) {
            return try answer(Request(JSON(message)), market)
        } catch {
            return [.answer(.refused(error))]
        }
    }

    /// The person tapped “Confirm” on this sheet. A tap on a sheet that isn't open any more changes nothing.
    public mutating func confirm(_ review: Review) -> [Action] {
        guard page?.openReview == review else { return [] }
        page?.openReview = nil
        orders[review.order.id] = review
        return [.answer(.confirmed(total: review.total))]
    }

    /// The person tapped “Cancel” or swiped the sheet down.
    public mutating func cancel(_ review: Review) -> [Action] {
        guard page?.openReview == review else { return [] }
        page?.openReview = nil
        return [.answer(.cancelled)]
    }

    private mutating func answer(_ request: Request, _ market: MarketSnapshot) throws(BridgeError) -> [Action] {
        switch request {
        case .sessionStart(let symbol):
            let session = try market.session(for: symbol)
            page?.hasSession = true
            return [.answer(.session(session))]
        case .priceRead(let symbol):
            return [.answer(.price(symbol, try market.price(of: symbol)))]
        case .orderReview(let order):
            return try review(order, market)
        case .pageClose:
            return [.answer(.closed)] + endVisit() + [.endVisit(.closed)]
        }
    }

    private mutating func review(_ order: Order, _ market: MarketSnapshot) throws(BridgeError) -> [Action] {
        if let confirmed = orders[order.id] { return try answerAgain(order, confirmed) }
        let (price, total) = try market.priceAndTotal(of: order)
        guard market.orderTypes.contains(order.type) else { throw .notAvailable }
        guard page?.openReview == nil else { throw .busy }
        reviewsOpened += 1
        let review = Review(number: reviewsOpened, order: order, price: price, total: total)
        page?.openReview = review
        return [.openSheet(review)]
    }

    /// The page didn't get the answer the first time, so it gets the same one, also while another sheet is open.
    /// A different order under this number is refused. The same answer would tell the person that it was confirmed.
    private func answerAgain(_ order: Order, _ confirmed: Review) throws(BridgeError) -> [Action] {
        guard confirmed.order == order else { throw .badBody }
        return [.answer(.confirmed(total: confirmed.total))]
    }
}
