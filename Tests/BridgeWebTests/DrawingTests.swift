import BridgeWeb
import Testing
import WebKit

/// The page writes its form only after it has its session. So the screen waits until that is drawn, or a person would see
/// neither the placeholder nor the form.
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

    /// The test holds the old web view, so its page goes on and draws in the end.
    @Test(arguments: End.allCases)
    func aLateFrameOfAnOldVisitDoesNothing(end: End) async throws {
        let app = try TestApp(folder: PageFolder(start: heldFrames))
        let old = try await app.openUntilItWantsToDraw()
        let other = RecordingScreen()
        var otherPage: BridgedPage?
        switch end {
        case .tryAgain: app.page?.tryAgain()
        case .webProcess: try app.endWebProcess()
        case .close: app.page?.close()
        case .anotherScreen: otherPage = app.bridge.open(try symbol("KOI"), on: other)
        }
        try await old.drawBothFrames()
        app.clock.advance(by: .seconds(1))
        for _ in 1...2 { try await app.clock.letTheSleeperLook() }
        #expect(!(app.screen.steps + other.steps).contains(.ready))
        switch end {
        case .tryAgain, .webProcess: try await app.screen.drawAndExpectReady(after: [.show, .show])
        case .close: #expect(app.screen.steps == [.show])
        case .anotherScreen: try await other.drawAndExpectReady(after: [.show])
        }
        _ = otherPage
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
    }
}

extension RecordingScreen {
    fileprivate func drawAndExpectReady(after steps: [Step]) async throws {
        #expect(self.steps == steps)
        try await #require(webView).drawBothFrames()
        try await wait(for: "ready") { self.steps == steps + [.ready] }
    }
}
