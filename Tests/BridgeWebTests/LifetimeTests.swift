import BridgeContract
import BridgeHost
import Foundation
import Testing
import WebKit

@testable import BridgeWeb

extension WebViewTests {
    /// The bridge stays, as in the app. The screen may also go away without a word.
    @Test(arguments: [true, false])
    func theScreenIsFreedAfterClosing(saysSo: Bool) async throws {
        let app = try TestApp()
        app.bridge.prepareView()
        weak var goneScreen: RecordingScreen?
        weak var gonePage: BridgedPage?
        weak var goneView: WKWebView?
        weak var goneListener: AnyObject?
        weak var goneHandlers: WKUserContentController?
        do {
            let screen = RecordingScreen()
            let page = app.bridge.open(try symbol("KOI"), on: screen)
            screen.page = page
            try await wait(for: "the page") { screen.steps == [.show, .ready] }
            try await screen.webView?.run("review(order)", ["order": order])
            try await wait(for: "the sheet") { screen.sheets.count == 1 }
            app.bridge.send(.appActive(false))
            (goneScreen, gonePage, goneView) = (screen, page, screen.webView)
            (goneListener, goneHandlers) = (goneView?.navigationDelegate, goneView?.configuration.userContentController)
            #expect(goneView != nil && goneListener != nil && goneHandlers != nil)
            if saysSo { page.close() }
        }
        try await wait(for: "the end of the screen") { goneScreen == nil && gonePage == nil && goneView == nil }
        try await wait(for: "the end of the listener") { goneListener == nil && goneHandlers == nil }
        app.bridge.send(.appActive(true))
        _ = try await app.open()
        #expect(app.screen.steps == [.show, .ready])
        #expect(app.bridge.orders.isEmpty)
    }

    /// The page object belongs to the screen. Without it nobody could close the page, so its view goes too.
    @Test func aPageThatIsLetGoLeavesItsScreen() async throws {
        let app = try TestApp()
        var page: BridgedPage? = app.bridge.open(try symbol("KOI"), on: app.screen)
        try await wait(for: "the page") { app.screen.steps == [.show, .ready] }
        #expect(page != nil && app.screen.shownViews == 1)
        page = nil
        try await wait(for: "the end of the view") { app.screen.shownViews == 0 && app.clock.sleepers == 0 }
    }

    @Test func keepsAtMostOnePreparedView() async throws {
        let app = try TestApp()
        app.bridge.prepareView()
        weak let first = app.bridge.prepared
        #expect(first != nil)
        app.bridge.prepareView()
        #expect(app.bridge.prepared === first)

        // It is used, and replaced as soon as the page is ready.
        let used = try await app.open()
        #expect(used === first)
        weak let second = app.bridge.prepared
        #expect(second != nil)
        #expect(second !== used)
        app.page?.close()
        #expect(app.bridge.prepared === second)

        // After a warning about memory there is none any more, also not after the next page.
        app.bridge.dropPreparedView()
        try await wait(for: "the end of the prepared view") { second == nil }
        _ = try await app.open()
        #expect(app.bridge.prepared == nil)
    }

    /// Two pages that load at once would slow each other down, and the person waits for the first.
    @Test func theNextViewIsPreparedWhenThePageIsReady() async throws {
        let app = try TestApp(folder: PageFolder(start: ""))
        app.bridge.prepareView()
        let page = app.bridge.open(try symbol("KOI"), on: app.screen)
        #expect(app.bridge.prepared == nil)
        let webView = try #require(app.screen.webView)
        try await webView.waitUntilItsScriptRan()
        #expect(app.bridge.prepared == nil)
        try await webView.run("await start()")
        #expect(app.bridge.prepared != nil)
        page.close()
    }

    /// A page that is prepared has no visit, so none of its messages could be answered.
    @Test func aPreparedPageIsLoadedButRunsNoScript() async throws {
        let app = try TestApp()
        app.bridge.prepareView()
        let webView = try #require(app.bridge.prepared)
        try await webView.waitUntilLoaded()
        // The style of the page.
        #expect(try await webView.run("return document.links[0].getBoundingClientRect().height") as? Int == 40)
        // What stands in `noscript` is only there for a page that may not run one. That is certain from the start.
        #expect(try await webView.run("return document.querySelector('noscript').children.length") as? Int == 1)
        #expect(try await webView.run("return typeof window.start") as? String == "undefined")
        #expect(app.screen.steps == [])
        #expect(try await app.open() === webView)
        #expect(try await webView.run("return typeof window.start") as? String == "function")
        #expect(app.screen.steps == [.show, .ready])
    }

    @Test func aPreparedViewWithoutItsWebProcessIsNotUsed() async throws {
        let app = try TestApp()
        app.bridge.prepareView()
        let dead = try #require(app.bridge.prepared)
        dead.navigationDelegate?.webViewWebContentProcessDidTerminate?(dead)
        #expect(try await app.open() !== dead)
        // It was no crash of a page. The next one is the first, and the form opens again.
        try app.endWebProcess()
        _ = try await app.visit(2)
    }

    /// iOS can end both web processes at once, and WebKit reports one after the other. If the new visit took the view
    /// that waited, the second report would count as its crash, and the person would have to try again.
    @Test func afterACrashTheNewVisitDoesNotTakeThePreparedView() async throws {
        let app = try TestApp()
        app.bridge.prepareView()
        let crashed = try await app.open()
        let prepared = try #require(app.bridge.prepared)
        try app.endWebProcess()
        #expect(app.screen.webView !== prepared)
        prepared.navigationDelegate?.webViewWebContentProcessDidTerminate?(prepared)
        #expect(app.screen.steps == [.show, .ready, .show])

        _ = try await app.visit(2)
        #expect(app.screen.steps == [.show, .ready, .show, .ready])
        let next = try #require(app.bridge.prepared)
        #expect(next !== prepared)
        // A late report about an old view says nothing about the one that waits now.
        crashed.navigationDelegate?.webViewWebContentProcessDidTerminate?(crashed)
        #expect(app.bridge.prepared === next)
    }

    /// Not only the first crash can take the waiting view along.
    @Test func afterASecondCrashTryAgainDoesNotTakeThePreparedView() async throws {
        let app = try TestApp()
        app.bridge.prepareView()
        _ = try await app.open()
        try app.endWebProcess()
        _ = try await app.visit(2)
        let prepared = try #require(app.bridge.prepared)
        try app.endWebProcess()
        #expect(app.screen.steps.last == .ended(.failed))
        app.page?.tryAgain()
        #expect(app.screen.webView !== prepared)
        prepared.navigationDelegate?.webViewWebContentProcessDidTerminate?(prepared)
        _ = try await app.visit(3)
    }

    @Test func afterAWarningAboutMemoryACrashPreparesNoView() async throws {
        let app = try TestApp()
        app.bridge.prepareView()
        _ = try await app.open()
        app.bridge.dropPreparedView()
        try app.endWebProcess()
        _ = try await app.visit(2)
        #expect(app.bridge.prepared == nil)
    }

    /// One bridge for all screens, so the same order number never leads to a second order.
    @Test func theNextScreenKnowsTheOrdersOfTheOneBefore() async throws {
        let app = try TestApp()
        let review = try await app.openSheet(app.open())
        app.page?.confirm(review)
        app.page?.close()
        let screen = RecordingScreen()
        let page = app.bridge.open(try symbol("KOI"), on: screen)
        try await wait(for: "the page") { screen.steps == [.show, .ready] }
        let answer = try await screen.webView?.ask("order.review", order)
        #expect(try answer == json(#"{ "v": 1, "ok": true, "body": { "result": "confirmed", "total": "15675" } }"#))
        #expect(screen.steps == [.show, .ready])
        #expect(app.bridge.orders.count == 1)
        page.close()
    }

    @Test func aSecondScreenTakesThePlaceOfTheFirst() async throws {
        let app = try TestApp()
        let review = try await app.openSheet(app.open())
        let screen = RecordingScreen()
        let second = app.bridge.open(try symbol("KOI"), on: screen)
        #expect(app.screen.steps == [.show, .ready, .openSheet(review), .closeSheet, .ended(.closed)])
        #expect(app.screen.shownViews == 0)
        // Whatever the first screen does late, the page of the second stays.
        app.page?.confirm(review)
        app.page?.tryAgain()
        app.page?.close()
        try await wait(for: "the second page") { screen.steps == [.show, .ready] }
        #expect(app.screen.steps.count == 5)
        #expect(app.bridge.orders.isEmpty)
        second.close()
    }

    /// What the first page still holds in its hands doesn't count for the second.
    @Test func onlyTheOpenPageMayDecide() async throws {
        let app = try TestApp()
        _ = try await app.open()
        let old = try #require(app.page)
        let webView = try await app.open()
        let review = try await app.openSheet(webView)
        old.confirm(review)
        old.cancel(review)
        #expect(app.bridge.orders.isEmpty)
        #expect(try await webView.run("return outcome") as? String == "waiting")
        app.page?.confirm(review)
        #expect(try await webView.outcome() == confirmed())
    }

    /// Otherwise the next bridge for its page would be taken for a second one, and the app would stop.
    @Test func aBridgeThatIsLetGoIsGoneAtOnce() {
        var stayed = 0
        for number in 1...2_000 {
            weak var gone: WebBridge?
            do {
                let bridge = newBridge(URL(filePath: "/tmp/page-\(number)"))
                gone = bridge
                #expect(bridge.orders.isEmpty)
            }
            if gone != nil { stayed += 1 }
        }
        #expect(stayed == 0)
    }

    /// Two bridges for the same page would each allow the same order once. A slash at the end makes no other folder.
    @Test func aSecondBridgeAtTheSameTimeStopsTheApp() async throws {
        let folder = try PageFolder()
        for _ in 1...2 { useABridge(folder.url) }
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            await MainActor.run {
                let bridges = [URL.DirectoryHint.isDirectory, .notDirectory].map {
                    newBridge(URL(filePath: "/tmp/page", directoryHint: $0))
                }
                print(bridges.count)
            }
        }
        let output = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
        #expect(output.contains("A second bridge wouldn't know the orders of the first."))
    }
}

/// One after the other is fine.
@MainActor
private func useABridge(_ folder: URL) {
    #expect(newBridge(folder).orders.isEmpty)
}

@MainActor
private func newBridge(_ folder: URL) -> WebBridge {
    WebBridge(folder: folder, market: { madeUpMarket() }, openOutside: { _ in })
}
