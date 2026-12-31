import BridgeContract
import Testing

@testable import BridgeHost

private let sessionStart = message("session.start", ["symbol": "KOI"])

@Test func aNewVisitClosesTheSheetWithoutAnOrder() throws {
    var page = try OpenPage()
    let review = try page.openSheet()
    let actions = page.host.startVisit()
    let visit = try #require(actions.visit)
    #expect(actions == [.closeSheet, .startVisit(visit)])
    #expect(visit != page.visit)
    #expect(page.host.confirm(review) == [])
    #expect(page.host.orders.isEmpty)
}

@Test func leavingThePageClosesTheSheetWithoutAnOrder() throws {
    var page = try OpenPage()
    let review = try page.openSheet()
    #expect(page.host.endVisit() == [.closeSheet])
    #expect(page.host.confirm(review) == [])
    #expect(page.host.orders.isEmpty)
    #expect(page.host.endVisit() == [])
}

@Test func thePageClosesItself() throws {
    var page = try OpenPage()
    #expect(page.send(message("page.close")) == [.answer(.closed), .endVisit(.closed)])
    #expect(page.send(priceRead) == [])
}

@Test func aPageThatClosesItselfClosesTheSheetWithoutAnOrder() throws {
    var page = try OpenPage()
    let review = try page.openSheet()
    #expect(page.send(message("page.close")) == [.answer(.closed), .closeSheet, .endVisit(.closed)])
    #expect(page.host.confirm(review) == [])
    #expect(page.host.orders.isEmpty)
}

/// The new page asks for the same order again. A late tap on the sheet of the old page is no answer to that.
@Test func anAnswerForAnOldVisitIsDropped() throws {
    var page = try OpenPage()
    let old = try page.openSheet()
    page.visit = try #require(page.host.startVisit().visit)
    #expect(page.host.confirm(old) == [])
    #expect(page.host.cancel(old) == [])
    let new = try page.openSheet()
    #expect(page.host.confirm(old) == [])
    #expect(page.host.cancel(old) == [])
    #expect(page.host.orders.isEmpty)
    #expect(page.host.confirm(new) == (try confirmed("15675")))
}

@Test func aMessageOfAnOldVisitChangesNothing() throws {
    var page = try OpenPage()
    let old = page.visit
    let current = try #require(page.host.startVisit().visit)
    page.visit = old
    #expect(page.send(priceRead) == [])
    #expect(page.send(orderReview()) == [])
    #expect(page.send(message("page.close")) == [])
    #expect(page.send(message("wallet.read")) == [])
    page.visit = current
    #expect(page.send(priceRead) == [.answer(.price(try symbol("KOI"), try amount("10450")))])
}

@Test func aStrangerOfAnOldVisitGetsTheSameAnswerAsEveryStranger() throws {
    var page = try OpenPage()
    #expect(page.host.startVisit().visit != nil)
    let stranger = Sender(scheme: "https", host: "example.com", port: 0, isMainFrame: true)
    #expect(page.send(priceRead, from: stranger) == refused(.notAllowed))
}

@Test func aPageThatHasNotStartedInTimeIsEnded() throws {
    #expect(BridgeHost.timeToStart == .seconds(5))
    var page = try OpenPage()
    #expect(page.send(priceRead).count == 1)
    #expect(page.host.timeToStartIsOver(in: page.visit) == [.endVisit(.failed)])
    #expect(page.send(sessionStart) == [])
    #expect(page.host.timeToStartIsOver(in: page.visit) == [])
}

@Test func aPageThatHasNotStartedInTimeTakesItsSheetAlong() throws {
    var page = try OpenPage()
    let review = try page.openSheet()
    #expect(page.host.timeToStartIsOver(in: page.visit) == [.closeSheet, .endVisit(.failed)])
    #expect(page.host.confirm(review) == [])
    #expect(page.host.orders.isEmpty)
}

@Test func aPageThatHasStartedInTimeStays() throws {
    var page = try OpenPage()
    #expect(page.send(sessionStart).count == 1)
    #expect(page.host.timeToStartIsOver(in: page.visit) == [])
    #expect(page.send(priceRead).count == 1)
}

/// Without a session the page can't show its form, so the person would look at an empty page forever.
@Test func aRefusedSessionIsNoStart() throws {
    var page = try OpenPage()
    #expect(page.send(message("session.start", ["symbol": "NONE"])) == refused(.badBody))
    let frame = Sender(scheme: "bridge-page", host: "order", port: 0, isMainFrame: false)
    #expect(page.send(sessionStart, from: frame) == refused(.notAllowed))
    #expect(page.host.timeToStartIsOver(in: page.visit) == [.endVisit(.failed)])
}

@Test func eachVisitHasItsOwnTimeToStart() throws {
    var page = try OpenPage()
    let old = page.visit
    #expect(page.send(sessionStart).count == 1)
    page.visit = try #require(page.host.startVisit().visit)
    #expect(page.host.timeToStartIsOver(in: old) == [])
    #expect(page.host.timeToStartIsOver(in: page.visit) == [.endVisit(.failed)])
}

@Test func theFirstCrashStartsANewVisitWithoutAnOrder() throws {
    var page = try OpenPage()
    let review = try page.openSheet()
    let actions = page.host.webProcessEnded(in: page.visit, at: .seconds(100))
    let visit = try #require(actions.visit)
    #expect(actions == [.closeSheet, .startVisit(visit)])
    #expect(visit != page.visit)
    #expect(page.host.confirm(review) == [])
    #expect(page.host.orders.isEmpty)
}

@Test(arguments: [Duration.zero, .seconds(1), .seconds(30)])
func theSecondCrashWithinThirtySecondsEndsTheVisit(later: Duration) throws {
    var page = try OpenPage()
    page.visit = try #require(page.host.webProcessEnded(in: page.visit, at: .seconds(100)).visit)
    let review = try page.openSheet()
    #expect(
        page.host.webProcessEnded(in: page.visit, at: .seconds(100) + later) == [.closeSheet, .endVisit(.failed)])
    #expect(page.host.confirm(review) == [])
    #expect(page.send(priceRead) == [])
    #expect(page.host.orders.isEmpty)
}

/// Thirty seconds count from the last crash, not from the first one.
@Test func aCrashAfterThirtySecondsStartsANewVisit() throws {
    var page = try OpenPage()
    page.visit = try #require(page.host.webProcessEnded(in: page.visit, at: .seconds(100)).visit)
    page.visit = try #require(page.host.webProcessEnded(in: page.visit, at: .milliseconds(130_001)).visit)
    #expect(page.host.webProcessEnded(in: page.visit, at: .seconds(140)) == [.endVisit(.failed)])
}

/// The cause is probably the same, whatever the person has done in between. They may always try again.
@Test(arguments: [true, false])
func aCrashCountsForTheNextFormToo(afterAFailure: Bool) throws {
    var page = try OpenPage()
    page.visit = try #require(page.host.webProcessEnded(in: page.visit, at: .seconds(100)).visit)
    if afterAFailure {
        #expect(page.host.webProcessEnded(in: page.visit, at: .seconds(110)) == [.endVisit(.failed)])
    } else {
        #expect(page.host.endVisit() == [])
    }
    page.visit = try #require(page.host.startVisit().visit)
    #expect(page.host.webProcessEnded(in: page.visit, at: .seconds(125)) == [.endVisit(.failed)])
}

@Test func aCrashOfAnOldVisitDoesNotCount() throws {
    var page = try OpenPage()
    let old = page.visit
    page.visit = try #require(page.host.startVisit().visit)
    #expect(page.host.webProcessEnded(in: old, at: .seconds(100)) == [])
    #expect(page.send(priceRead).count == 1)
    #expect(page.host.webProcessEnded(in: page.visit, at: .seconds(101)).visit != nil)
}

@Test func afterAFailureThePersonMayTryAgain() throws {
    var page = try OpenPage()
    #expect(page.host.timeToStartIsOver(in: page.visit) == [.endVisit(.failed)])
    page.visit = try #require(page.host.startVisit().visit)
    #expect(page.send(sessionStart).count == 1)
    #expect(page.host.timeToStartIsOver(in: page.visit) == [])
}
