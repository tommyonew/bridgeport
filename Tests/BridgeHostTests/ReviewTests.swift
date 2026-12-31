import BridgeContract
import Testing

@testable import BridgeHost

@Test func theSheetShowsWhatTheAppWorkedOut() throws {
    var page = try OpenPage()
    let actions = page.send(orderReview())
    let review = try #require(actions.sheet)
    #expect(actions == [.openSheet(review)])
    #expect(review.order.side == .buy)
    #expect(review.order.symbol == (try symbol("KOI")))
    #expect(review.order.quantity == (try amount("1.5")))
    #expect(review.price == (try amount("10450")))
    #expect(review.total == (try amount("15675")))
    #expect(page.host.orders.isEmpty)
}

@Test func aLimitOrderKeepsItsOwnPrice() throws {
    var page = try OpenPage()
    let review = try page.openSheet(orderReview(limitPrice: "10400"))
    #expect(review.price == (try amount("10400")))
    #expect(review.total == (try amount("15600")))
    #expect(page.host.confirm(review) == (try confirmed("15600")))
}

/// Only the market knows how to round, so its total counts and not a multiplication in the bridge.
@Test func theTotalComesFromTheMarket() throws {
    var page = try OpenPage()
    let seven = try amount("7")
    page.market = MarketSnapshot(
        language: .en, format: page.market.format, orderTypes: [.market], prices: page.market.prices,
        total: { _, _ in seven })
    #expect(try page.openSheet().total == seven)
}

@Test func aConfirmedOrderIsStoredAsItStoodOnTheSheet() throws {
    var page = try OpenPage()
    let review = try page.openSheet()
    page.market = try madeUpMarket(koi: "20000")
    #expect(page.send(priceRead) == [.answer(.price(try symbol("KOI"), try amount("20000")))])
    #expect(page.host.confirm(review) == (try confirmed("15675")))
    #expect(page.host.orders == [review.order.id: review])
}

@Test func aCancelledOrderMayBeReviewedAgain() throws {
    var page = try OpenPage()
    let first = try page.openSheet()
    #expect(page.host.cancel(first) == [.answer(.cancelled)])
    #expect(page.host.orders.isEmpty)
    page.market = try madeUpMarket(koi: "10500")
    let second = try page.openSheet()
    #expect(second.total == (try amount("15750")))
    #expect(page.host.confirm(second) == (try confirmed("15750")))
    #expect(page.host.orders == [second.order.id: second])
}

@Test func whatThisVersionDoesNotOfferIsNotAvailable() throws {
    var page = try OpenPage(madeUpMarket(orderTypes: [.limit]))
    #expect(page.send(orderReview()) == refused(.notAvailable))
    #expect(page.send(orderReview(limitPrice: "10400")).sheet != nil)
}

@Test func aLimitPriceHasNoMoreDecimalsThanTheVersionAllows() throws {
    var page = try OpenPage()
    #expect(page.send(orderReview(limitPrice: "10400.5")) == refused(.badBody))
    page.market = try madeUpMarket(decimals: 2)
    #expect(page.send(orderReview(limitPrice: "10400.255")) == refused(.badBody))
    #expect(try page.openSheet(orderReview(limitPrice: "10400.25")).price == (try amount("10400.25")))
}

/// Such an order could be confirmed, but its answer couldn't be written.
@Test func aTotalThatFitsIntoNoMessageIsRefused() throws {
    var page = try OpenPage()
    #expect(page.send(orderReview(quantity: "999999999999")) == refused(.badBody))
    #expect(try page.openSheet(orderReview(quantity: "1")).total == (try amount("10450")))
}

/// A person could confirm it, and coins would change hands for nothing.
@Test func anOrderWhoseTotalIsZeroIsRefused() throws {
    var page = try OpenPage()
    #expect(page.send(orderReview(quantity: "0.00000001")) == refused(.badBody))
    #expect(page.send(orderReview(quantity: "0.00000001", limitPrice: "10400")) == refused(.badBody))
    #expect(page.host.orders.isEmpty)
    #expect(try page.openSheet(orderReview(quantity: "0.0001")).total == (try amount("1.045")))
    #expect(page.send(orderReview(secondID, quantity: "0.00000001")) == refused(.badBody))
    page.market = try madeUpMarket(orderTypes: [.limit])
    #expect(page.send(orderReview(secondID, quantity: "0.00000001")) == refused(.badBody))
}
