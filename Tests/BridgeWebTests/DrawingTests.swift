import BridgeWeb
import Testing
import WebKit

/// The page writes its form only after it has its session. So the screen waits until that is drawn, or a person would
/// see neither the placeholder nor the form.
extension WebViewTests {
    @Test func theScreenHearsReadyOnlyAfterThePageHasDrawnTwoFrames() async throws {
        let app = try TestApp(folder: PageFolder(start: heldFrames))
        let webView = try await app.openUntilItWantsToDraw()
        app.bridge.prepareView()
        app.bridge.send(.appActive(false))
        try await wait(for: "the event") { try await webView.run("return events.length") as? Int == 1 }
        #expect(app.screen.steps == [.show])
        try await webView.run("frame.next()")
        try await webView.waitUntilItWantsToDraw()
        #expect(app.screen.steps == [.show], "the first frame begins before the form is on the screen")
        try await webView.run("frame.next()")
        try await wait(for: "ready") { app.screen.steps == [.show, .ready] }
    }

    @Test func aPageThatDoesNotDrawIsReadyAfterASecond() async throws {
        let app = try TestApp(folder: PageFolder(start: heldFrames))
        let webView = try await app.openUntilItWantsToDraw()
        app.clock.advance(by: .milliseconds(999))
        // Two are asleep: this one, and the one for the start of the page.
        for _ in 1...2 { try await app.clock.letTheSleeperLook() }
        #expect(app.screen.steps == [.show])
        app.clock.advance(by: .milliseconds(1))
        try await wait(for: "ready") { app.screen.steps == [.show, .ready] }
        try await webView.drawBothFrames()
        #expect(app.screen.steps == [.show, .ready], "once in each visit")
    }

    enum End: CaseIterable { case tryAgain, webProcess, close, anotherScreen }

    /// The test holds the old web view, so its page goes on and draws in the end. The new visit wants to draw by then,
    /// and begins half a second later, so that only its own frames and its own time may count.
    @Test(arguments: End.allCases)
    func aLateFrameOfAnOldVisitDoesNothing(end: End) async throws {
        let app = try TestApp(folder: PageFolder(start: heldFrames))
        let old = try await app.openUntilItWantsToDraw()
        app.clock.advance(by: .milliseconds(500))
        let other = RecordingScreen()
        switch end {
        case .tryAgain: app.page?.tryAgain()
        case .webProcess: try app.endWebProcess()
        case .close: app.page?.close()
        case .anotherScreen: other.page = app.bridge.open(try symbol("KOI"), on: other)
        }
        let next = end == .close ? nil : end == .anotherScreen ? other : app.screen
        if next == nil { try await wait(for: "the end of all waiting") { app.clock.sleepers == 0 } }
        try await next?.webView?.waitUntilItWantsToDraw()
        try await old.drawBothFrames()
        app.clock.advance(by: .milliseconds(500))
        for _ in 1...3 { try await app.clock.letTheSleeperLook() }
        #expect(!(app.screen.steps + other.steps).contains(.ready))
        guard let next else { return }
        try await next.webView?.drawBothFrames()
        try await wait(for: "ready") { next.steps.last == .ready }
        #expect((app.screen.steps + other.steps).count { $0 == .ready } == 1)
    }

    /// A page may ask before a person could have done it.
    @Test func anOrderBeforeTheFirstFrameIsConfirmedAsAlways() async throws {
        let app = try TestApp(folder: PageFolder(start: heldFrames))
        let webView = try await app.openUntilItWantsToDraw()
        let review = try await app.openSheet(webView)
        app.page?.confirm(review)
        let confirmed = #"{ "v": 1, "ok": true, "body": { "result": "confirmed", "total": "15675" } }"#
        #expect(try await webView.outcome() == json(confirmed))
        try await webView.drawBothFrames()
        try await wait(for: "ready") { app.screen.steps.last == .ready }
        #expect(app.screen.steps == [.show, .openSheet(review), .ready])
        #expect(app.bridge.orders.count == 1)
    }
}

private let heldFrames = "frame.isHeld = true; await start();"

extension TestApp {
    /// Until the page has its session and the app waits for its first frame.
    fileprivate func openUntilItWantsToDraw() async throws -> WKWebView {
        try open(on: screen)
        let webView = try #require(screen.webView)
        try await webView.waitUntilItWantsToDraw()
        return webView
    }
}

extension WKWebView {
    fileprivate func waitUntilItWantsToDraw() async throws {
        try await waitUntilItsScriptRan()
        try await wait(for: "a wish to draw") { try await run("return window.frame?.waiting.length") as? Int == 1 }
    }

    fileprivate func drawBothFrames() async throws {
        for _ in 1...2 {
            try await waitUntilItWantsToDraw()
            try await run("frame.next()")
        }
        // WebKit reports to the app in this order, so the app knows of both frames when this answer is there.
        try await run("return 1")
    }
}
