import BridgeContract
import Testing

@testable import BridgeHost

@Test func aSecondReviewWhileTheSheetIsOpenIsBusy() throws {
    var page = try OpenPage()
    let review = try page.openSheet()
    #expect(page.send(orderReview()) == refused(.busy))
    #expect(page.send(orderReview(secondID, quantity: "900")) == refused(.busy))
    #expect(page.host.confirm(review) == (try confirmed("15675")))
    #expect(page.host.orders == [review.order.id: review])
}

@Test func theSameOrderIsNotPlacedTwice() throws {
    var page = try OpenPage()
    let review = try page.openSheet()
    #expect(page.host.confirm(review) == (try confirmed("15675")))
    page.market = try madeUpMarket(koi: "20000")
    #expect(page.send(orderReview()) == (try confirmed("15675")))
    #expect(page.send(orderReview(firstID.uppercased())) == (try confirmed("15675")))
    page.visit = try #require(page.host.startVisit().visit)
    #expect(page.send(orderReview()) == (try confirmed("15675")))
    #expect(page.host.orders == [review.order.id: review])
}

/// The same answer would tell the person that the other order was confirmed.
@Test func anotherOrderUnderAConfirmedNumberIsRefused() throws {
    var page = try OpenPage()
    let review = try page.openSheet()
    #expect(page.host.confirm(review) == (try confirmed("15675")))
    #expect(page.send(orderReview(quantity: "900")) == refused(.badBody))
    #expect(page.send(orderReview(limitPrice: "10450")) == refused(.badBody))
    #expect(page.host.orders == [review.order.id: review])
}

/// “Busy” would sound as if the order didn't exist, and the page might send it again under a new number.
@Test func aConfirmedOrderGetsItsAnswerWhileAnotherSheetIsOpen() throws {
    var page = try OpenPage()
    let first = try page.openSheet()
    #expect(page.host.confirm(first) == (try confirmed("15675")))
    let second = try page.openSheet(orderReview(secondID, quantity: "2"))
    #expect(page.send(orderReview()) == (try confirmed("15675")))
    #expect(page.host.confirm(second) == (try confirmed("20900")))
    #expect(page.host.orders == [first.order.id: first, second.order.id: second])
}

@Test func onlyTheFirstTapOnASheetCounts() throws {
    var page = try OpenPage()
    let first = try page.openSheet()
    #expect(page.host.confirm(first) == (try confirmed("15675")))
    #expect(page.host.confirm(first) == [])
    #expect(page.host.cancel(first) == [])
    #expect(page.host.orders == [first.order.id: first])
    let second = try page.openSheet(orderReview(secondID))
    #expect(page.host.cancel(second) == [.answer(.cancelled)])
    #expect(page.host.confirm(second) == [])
    #expect(page.host.orders == [first.order.id: first])
}

/// The second sheet shows the same order at the same price. Still, nobody has tapped on it.
@Test func aTapOnAnOldSheetDoesNotCountForTheNextOne() throws {
    var page = try OpenPage()
    let old = try page.openSheet()
    #expect(page.host.cancel(old) == [.answer(.cancelled)])
    let new = try page.openSheet()
    #expect(page.host.confirm(old) == [])
    #expect(page.host.cancel(old) == [])
    #expect(page.host.orders.isEmpty)
    #expect(page.host.confirm(new) == (try confirmed("15675")))
}

@Test func theErrorsOfAReviewComeInTheOrderOfTheSpec() throws {
    var page = try OpenPage(madeUpMarket(orderTypes: [.limit], decimals: 2))
    let review = try page.openSheet(orderReview(limitPrice: "10400.25"))
    #expect(page.send(orderReview(symbol: "NONE")) == refused(.badBody))
    #expect(page.send(orderReview(quantity: "999999999999")) == refused(.badBody))
    #expect(page.send(orderReview()) == refused(.notAvailable))
    #expect(page.send(orderReview(limitPrice: "10400.25")) == refused(.busy))
    page.market = try madeUpMarket(orderTypes: [.market], decimals: 2)
    #expect(page.send(orderReview(limitPrice: "10400.255")) == refused(.badBody))
    #expect(page.send(orderReview(limitPrice: "10400.25")) == refused(.notAvailable))
    #expect(page.host.confirm(review) == (try confirmed("15600.375")))
}
