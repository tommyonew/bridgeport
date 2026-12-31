import BridgeContract
import Testing
import WebKit

@testable import BridgeWeb

extension WebViewTests {
    /// Afterwards one page works, shown by an order, or there is none, and no screen still shows one.
    @Test(arguments: Cause.allCases.flatMap { cause in
        Call.allCases.filter { !cause.callbacks(for: $0).isEmpty }.map { (cause, $0) }
    })
    func aScreenMayCallFromInsideEveryCallback(cause: Cause, call: Call) async throws {
        for callback in cause.callbacks(for: call) {
            let trial = try Trial(cause, callback, call)
            try await trial.prepare()
            try await trial.run()
            try await trial.expectOneOrNone()
        }
    }

    /// Both calls come before the first one is carried out. A person who has confirmed and leaves at once has an order.
    @Test(arguments: [true, false])
    func callsThatWaitKeepTheirOrder(confirmsFirst: Bool) async throws {
        let app = try TestApp()
        let webView = try await app.open()
        app.screen.inside[.openSheet] = { [app] in
            guard let page = app.page, let review = app.screen.sheets.last else { return }
            if confirmsFirst { page.confirm(review) }
            page.close()
            if !confirmsFirst { page.confirm(review) }
        }
        try await webView.run("review(order)", ["order": order])
        try await wait(for: "the page to go") { app.screen.shownViews == 0 }
        #expect(app.bridge.orders.count == (confirmsFirst ? 1 : 0))
    }
}

/// Why the first screen hears something.
enum Cause: CaseIterable {
    case theFirstVisit, aReload, aCrash, aSecondCrash, thePageClosesItself, theTimeLimit, aSecondScreen

    /// “Confirm” and “Cancel” need a sheet.
    func callbacks(for call: Call) -> [RecordingScreen.Callback] {
        guard call == .confirm || call == .cancel else { return callbacks }
        return switch self {
        case .theFirstVisit: [.openSheet]
        case .theTimeLimit: []
        default: callbacks
        }
    }

    private var callbacks: [RecordingScreen.Callback] {
        switch self {
        case .theFirstVisit: [.show, .pageIsReady, .openSheet]
        case .aReload, .aCrash: [.closeSheet, .show, .pageIsReady]
        case .aSecondCrash, .thePageClosesItself, .aSecondScreen: [.closeSheet, .pageEnded]
        case .theTimeLimit: [.pageEnded]
        }
    }
}

/// What the first screen calls then.
enum Call: CaseIterable {
    case confirm, cancel, tryAgain, close, openAgain, openAnother, sendAndPrepare
}

@MainActor
private final class Trial {
    let app: TestApp
    let koi: Symbol
    let (second, third) = (RecordingScreen(), RecordingScreen())
    let (cause, callback, call): (Cause, RecordingScreen.Callback, Call)
    var pages: [BridgedPage] = []

    init(_ cause: Cause, _ callback: RecordingScreen.Callback, _ call: Call) throws {
        (self.cause, self.callback, self.call) = (cause, callback, call)
        koi = try symbol("KOI")
        app = try TestApp(folder: PageFolder(start: cause == .theTimeLimit ? "" : "await start();"))
    }

    var first: RecordingScreen { app.screen }

    /// Whose page works at the end. A new page takes the place of the one before, and nothing else does.
    var worker: RecordingScreen? {
        switch (call, cause) {
        case (.openAgain, _): first
        case (.openAnother, _): third
        case (_, .aSecondScreen): second
        case (.tryAgain, _): first
        case (.close, _), (_, .aSecondCrash), (_, .thePageClosesItself), (_, .theTimeLimit): nil
        case (_, .theFirstVisit), (_, .aReload), (_, .aCrash): first
        }
    }

    func open(on screen: RecordingScreen) { pages.append(app.bridge.open(koi, on: screen)) }

    /// A page with an open sheet, if the cause needs one.
    func prepare() async throws {
        guard cause != .theFirstVisit else { return }
        open(on: first)
        if cause == .theTimeLimit {
            try await first.webView?.waitUntilItsScriptRan()
            return try app.folder.write(start: "await start();")
        }
        var webView = try await app.visit(1)
        if cause == .aSecondCrash {
            try app.endWebProcess()
            webView = try await app.visit(2)
        }
        _ = try await app.openSheet(webView)
    }

    func run() async throws {
        first.inside[callback] = { [self] in makeTheCall() }
        let webView = first.webView
        switch cause {
        case .theFirstVisit:
            open(on: first)
            if callback == .openSheet { try await app.visit(1).run("review(order)", ["order": order]) }
        case .aReload: try await webView?.run("location.reload()")
        case .aCrash, .aSecondCrash: try app.endWebProcess()
        case .thePageClosesItself: _ = try await webView?.ask("page.close")
        case .theTimeLimit: app.clock.advance(by: .seconds(5))
        case .aSecondScreen: open(on: second)
        }
        try await wait(for: "\(callback)") { first.inside.isEmpty }
        // The app has done with the old page, so it hears nothing any more, although this test still holds it.
        guard callback == .closeSheet, call == .sendAndPrepare else { return }
        #expect(try await webView?.run("return events.length") as? Int == 0, "\(cause)")
    }

    private func makeTheCall() {
        let page = app.bridge.openPage
        let sheet = first.sheets.last
        #expect(sheet != nil || call != .confirm && call != .cancel, "\(call) without a sheet in \(callback)")
        switch call {
        case .confirm: sheet.map { page?.confirm($0) }
        case .cancel: sheet.map { page?.cancel($0) }
        case .tryAgain: page?.tryAgain()
        case .close: page?.close()
        case .openAgain: open(on: first)
        case .openAnother: open(on: third)
        case .sendAndPrepare:
            app.bridge.send(.appActive(false))
            app.bridge.prepareView()
            app.bridge.dropPreparedView()
        }
    }

    func expectOneOrNone() async throws {
        let what = Comment("\(call) in \(callback)")
        if let worker { try await expectAnOrder(on: worker, what) }
        for screen in [first, second, third] where screen !== worker {
            #expect(screen.shownViews == 0, what)
            #expect(screen.state != .show && screen.state != .ready || call == .close, what)
            #expect(!screen.showsASheet, what)
        }
        app.bridge.openPage?.close()
        #expect(first.shownViews + second.shownViews + third.shownViews == 0, what)
        try await wait(for: "the end of the timers") { app.clock.sleepers == 0 }
    }

    /// With a number of its own, because the one of the first sheet may be confirmed already.
    private func expectAnOrder(on screen: RecordingScreen, _ what: Comment) async throws {
        try await wait(for: "\(what) to leave a page that works") { screen.state == .ready }
        #expect(screen.shownViews == 1, what)
        let page = try #require(app.bridge.openPage)
        #expect(app.bridge.orders.count == (callback == .openSheet && call == .confirm ? 1 : 0), what)
        if screen.showsASheet, let review = screen.sheets.last { page.cancel(review) }

        let webView = try #require(screen.webView)
        let sheets = screen.sheets.count
        let next = order.merging(["orderId": "3f2b8c1e-5d47-4a90-9b6e-0c7d1a2e4f59"]) { $1 }
        try await wait(for: "the session") { try await webView.run("return window.session") != nil }
        try await webView.run("review(order)", ["order": next])
        try await wait(for: "the sheet") { screen.sheets.count > sheets }
        let review = try #require(screen.sheets.last)
        page.confirm(review)
        #expect(try await webView.outcome() == confirmed(), what)
        #expect(app.bridge.orders[review.order.id] == review, what)
    }
}

extension RecordingScreen {
    /// The last step that isn't about a sheet.
    fileprivate var state: Step? {
        steps.last { if case .openSheet = $0 { false } else { $0 != .closeSheet } }
    }

    fileprivate var showsASheet: Bool {
        steps.last { if case .openSheet = $0 { true } else { $0 == .closeSheet } }.map { $0 != .closeSheet } ?? false
    }
}
