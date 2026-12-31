import Testing
import WebKit

extension WebViewTests {
    @Test func aPageThatNeverStartsEndsAfterFiveSeconds() async throws {
        let app = try TestApp(folder: PageFolder(start: "window.isLoaded = true;"))
        let page = app.bridge.open(try symbol("KOI"), on: app.screen)
        let webView = try #require(app.screen.webView)
        try await wait(for: "the page") { try await webView.run("return window.isLoaded") as? Bool == true }
        app.clock.advance(by: .milliseconds(4_999))
        try await app.clock.letTheSleeperLook()
        #expect(try await webView.ask("price.read", ["symbol": "KOI"]) == price("10450"))
        #expect(app.screen.steps == [.show])
        app.clock.advance(by: .milliseconds(1))
        try await wait(for: "the end") { app.screen.steps == [.show, .ended(.failed)] }
        #expect(app.screen.shownViews == 0)

        // “Try again” gets five seconds of its own.
        page.tryAgain()
        app.clock.advance(by: .milliseconds(4_999))
        let next = try #require(app.screen.webView)
        try await wait(for: "the page") { try await next.run("return window.isLoaded") as? Bool == true }
        #expect(app.screen.steps == [.show, .ended(.failed), .show])
        app.clock.advance(by: .milliseconds(1))
        try await wait(for: "the end") { app.screen.steps == [.show, .ended(.failed), .show, .ended(.failed)] }
    }

    @Test func aPageThatHasItsSessionMayStay() async throws {
        let app = try TestApp()
        let webView = try await app.open()
        app.clock.advance(by: .seconds(3_600))
        try await wait(for: "the end of the timer") { app.clock.sleepers == 0 }
        #expect(try await webView.ask("price.read", ["symbol": "KOI"]) == price("10450"))
        #expect(app.screen.steps == [.show, .ready])
    }

    @Test func theEndOfTheWebProcessStartsANewVisit() async throws {
        let app = try TestApp()
        let review = try await app.openSheet(app.open())
        try app.endWebProcess()
        let webView = try await app.visit(2)
        #expect(app.screen.steps == [.show, .ready, .openSheet(review), .closeSheet, .show, .ready])
        #expect(app.bridge.orders.isEmpty)
        #expect(try await webView.ask("price.read", ["symbol": "KOI"]) == price("10450"))
    }

    @Test func theSecondEndWithinThirtySecondsEndsTheVisit() async throws {
        let app = try TestApp()
        _ = try await app.open()
        app.clock.advance(by: .seconds(100))
        try app.endWebProcess()
        _ = try await app.visit(2)
        app.clock.advance(by: .milliseconds(30_001))
        try app.endWebProcess()
        _ = try await app.visit(3)
        app.clock.advance(by: .seconds(30))
        try app.endWebProcess()
        #expect(app.screen.steps == [.show, .ready, .show, .ready, .show, .ready, .ended(.failed)])
        #expect(app.screen.shownViews == 0)
        app.page?.tryAgain()
        _ = try await app.visit(4)
    }
}
