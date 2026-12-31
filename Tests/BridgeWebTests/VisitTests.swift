import BridgeContract
import Foundation
import Testing
import WebKit

private let letGo = JSON.text("let go")

extension WebViewTests {
    @Test func theAnswerOfThePersonReachesThePage() async throws {
        let app = try TestApp()
        let webView = try await app.open()
        app.page?.cancel(try await app.openSheet(webView))
        #expect(try await webView.outcome() == json(#"{ "v": 1, "ok": true, "body": { "result": "cancelled" } }"#))
        #expect(app.bridge.orders.isEmpty)
        let review = try await app.openSheet(webView)
        #expect(review.total == (try amount("15675")))
        app.page?.confirm(review)
        #expect(try await webView.outcome() == confirmed())
        #expect(Array(app.bridge.orders.values) == [review])
    }

    /// The first one still gets its own answer.
    @Test func theSecondOfTwoQuickReviewsIsBusy() async throws {
        let app = try TestApp()
        let webView = try await app.open()
        let review = try await app.openSheet(webView)
        #expect(try await webView.ask("order.review", order) == json(#"{ "v": 1, "ok": false, "error": "busy" }"#))
        #expect(app.screen.steps == [.show, .ready, .openSheet(review)])
        app.page?.confirm(review)
        #expect(try await webView.outcome() == confirmed())
    }

    /// Every way that a page has to load itself again, with an open sheet each time.
    @Test(arguments: [
        "location.reload()", "location.href = location.href", "history.go(0)",
        "history.replaceState(null, '', 'other.html'); location.reload()",
        "document.head.append(Object.assign(document.createElement('meta'), { httpEquiv: 'refresh', content: '0' }))",
        """
        const form = document.body.appendChild(document.createElement("form"));
        Object.assign(form, { method: "post", action: location.href }).submit();
        """,
    ])
    func aReloadStartsANewVisit(script: String) async throws {
        let app = try TestApp()
        let review = try await app.openSheet(app.open())
        try await app.screen.webView?.run(script)
        let webView = try await app.visit(2)
        #expect(app.screen.steps == [.show, .ready, .openSheet(review), .closeSheet, .show, .ready])
        #expect(app.screen.shownViews == 1)
        app.page?.confirm(review)
        #expect(app.bridge.orders.isEmpty)
        #expect(try await webView.run("return window.outcome") == nil)
        #expect(webView.url?.absoluteString == "bridge-page://order/index.html?symbol=KOI")
    }

    /// The old page is still alive here, because the test holds its view.
    @Test func aLateMessageOfTheOldPageChangesNothing() async throws {
        let app = try TestApp()
        let old = try await app.open()
        app.page?.tryAgain()
        let new = try await app.visit(2)
        #expect(old !== new)
        await #expect(throws: (any Error).self) { try await old.ask("price.read", ["symbol": "KOI"]) }
        await #expect(throws: (any Error).self) { try await old.ask("page.close") }
        try await old.run("review(order)", ["order": order])
        #expect(try await old.outcome() == letGo)
        try await old.run("location.reload(); await new Promise((ring) => setTimeout(ring, 20))")
        #expect(app.screen.steps == [.show, .ready, .show, .ready])
        #expect(app.screen.webView === new)
        #expect(try await new.ask("price.read", ["symbol": "KOI"]) == price("10450"))
    }

    @Test func anAnswerAfterAReloadDoesNotArrive() async throws {
        let app = try TestApp()
        let old = try await app.open()
        let oldReview = try await app.openSheet(old)
        try await old.run("location.reload()")
        let new = try await app.visit(2)
        app.page?.confirm(oldReview)
        app.page?.cancel(oldReview)
        #expect(try await old.outcome() == letGo)
        // The new page asks for the same order. A late tap on the old sheet is no answer to that.
        let newReview = try await app.openSheet(new)
        app.page?.confirm(oldReview)
        app.page?.cancel(oldReview)
        #expect(app.bridge.orders.isEmpty)
        #expect(try await new.run("return outcome") as? String == "waiting")
        app.page?.confirm(newReview)
        #expect(try await new.outcome() == confirmed())
        #expect(Array(app.bridge.orders.values) == [newReview])
    }

    @Test(arguments: LeavingThePage.allCases)
    func aReplyThatNobodyWillGiveIsLetGo(way: LeavingThePage) async throws {
        let app = try TestApp()
        let old = try await app.open()
        let review = try await app.openSheet(old)
        try await way.leave(app, old)
        #expect(try await old.outcome() == letGo)
        #expect(app.screen.steps.prefix(4) == [.show, .ready, .openSheet(review), .closeSheet])
        #expect(old.superview == nil)
        app.page?.confirm(review)
        #expect(app.bridge.orders.isEmpty)
    }

    @Test func thePageClosesItself() async throws {
        let app = try TestApp()
        let webView = try await app.open()
        #expect(try await webView.ask("page.close") == json(#"{ "v": 1, "ok": true, "body": {} }"#))
        #expect(app.screen.steps == [.show, .ready, .ended(.closed)])
        #expect(app.screen.shownViews == 0)

        // The next page is no news for this screen.
        app.bridge.open(try symbol("KOI"), on: RecordingScreen()).close()
        #expect(app.screen.steps.count == 3)
    }

    @Test func aClosedPageStaysClosed() async throws {
        let app = try TestApp()
        _ = try await app.open()
        app.page?.close()
        app.page?.tryAgain()
        #expect(app.screen.steps == [.show, .ready])
        #expect(app.screen.shownViews == 0)
        try await wait(for: "the end of the timer") { app.clock.sleepers == 0 }
    }

    @Test func nothingIsKeptBetweenVisits() async throws {
        let app = try TestApp()
        let old = try await app.open()
        #expect(!old.configuration.websiteDataStore.isPersistent)
        try await old.run(
            """
            localStorage.setItem("note", "old");
            sessionStorage.setItem("note", "old");
            document.cookie = "note=old";
            history.replaceState("old", "");
            window.name = "old";
            location.reload();
            """)
        let new = try await app.visit(2)
        let found = try await new.run(
            """
            return [
              localStorage.length, sessionStorage.length, document.cookie, String(history.state), window.name,
            ].join("|");
            """)
        #expect(found as? String == "0|0||null|")
    }
}

/// All ways to end a visit while its sheet is open.
@MainActor
enum LeavingThePage: CaseIterable {
    case thePageClosesItself, thePageLoadsItselfAgain, thePersonLeaves, thePersonTriesAgain, theWebProcessEnds
    case anotherScreenOpens

    func leave(_ app: TestApp, _ webView: WKWebView) async throws {
        switch self {
        case .thePageClosesItself: _ = try await webView.ask("page.close")
        case .thePageLoadsItselfAgain: try await webView.run("location.reload()")
        case .thePersonLeaves: app.page?.close()
        case .thePersonTriesAgain: app.page?.tryAgain()
        case .theWebProcessEnds: try app.endWebProcess()
        case .anotherScreenOpens: _ = app.bridge.open(try symbol("KOI"), on: RecordingScreen())
        }
    }
}

private func confirmed() throws -> JSON {
    try json(#"{ "v": 1, "ok": true, "body": { "result": "confirmed", "total": "15675" } }"#)
}
