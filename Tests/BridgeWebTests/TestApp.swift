import BridgeContract
import BridgeHost
import BridgeWeb
import Foundation
import Testing
import WebKit

/// All tests with a real web view, one after the other, because each has a web process of its own.
@MainActor @Suite(.serialized, .timeLimit(.minutes(1)))
struct WebViewTests {}

/// An app with one bridge, a page out of a folder of the test, and one screen for it.
@MainActor
final class TestApp {
    /// What the bridge asks for or reports outside of a screen.
    @MainActor final class World {
        var price = "10450"
        var sign = "$"
        var opened: [String] = []
    }

    let folder: PageFolder
    let world = World()
    let clock = TestClock()
    let screen = RecordingScreen()
    let bridge: WebBridge
    private(set) var page: BridgedPage?

    init(folder: PageFolder? = nil) throws {
        let folder = try folder ?? PageFolder()
        self.folder = folder
        bridge = WebBridge(
            folder: folder.url, market: { [world] in madeUpMarket(koi: world.price, sign: world.sign) },
            openOutside: { [world] in world.opened.append($0.absoluteString) }, clock: clock)
    }

    /// Opens the page and waits until it has its session.
    func open() async throws -> WKWebView {
        let visits = screen.steps.count { $0 == .ready }
        try open(on: screen)
        return try await visit(visits + 1)
    }

    func open(on screen: RecordingScreen) throws {
        page = bridge.open(try symbol("KOI"), on: screen)
    }

    /// Waits until the page is ready for the first, second or third time.
    func visit(_ number: Int, at place: SourceLocation = #_sourceLocation) async throws -> WKWebView {
        try await wait(for: "visit \(number)", at: place) { screen.steps.count { $0 == .ready } == number }
        let webView = try #require(screen.webView, sourceLocation: place)
        try await wait(for: "the session", at: place) { try await webView.run("return window.session") != nil }
        return webView
    }

    /// Asks for a review and waits for the sheet.
    func openSheet(_ webView: WKWebView, at place: SourceLocation = #_sourceLocation) async throws -> Review {
        let sheets = screen.sheets.count
        try await webView.run("review(order)", ["order": order])
        try await wait(for: "the sheet", at: place) { screen.sheets.count > sheets }
        return try #require(screen.sheets.last, sourceLocation: place)
    }

    func endWebProcess(at place: SourceLocation = #_sourceLocation) throws {
        let webView = try #require(screen.webView, sourceLocation: place)
        webView.navigationDelegate?.webViewWebContentProcessDidTerminate?(webView)
    }
}

let order = [
    "orderId": "3f2b8c1e-5d47-4a90-9b6e-0c7d1a2e4f58", "symbol": "KOI", "side": "buy", "type": "market", "quantity": "1.5",
]

extension WKWebView {
    /// Values go to the page as arguments and never into the text of the script. WebKit may wait for the page without
    /// end, and nothing stops it then. So a test looks for the result instead of awaiting it.
    @discardableResult
    func run(
        _ script: String, _ arguments: [String: Any] = [:], at place: SourceLocation = #_sourceLocation
    ) async throws -> Any? {
        let result = Later<Result<Any?, any Error>>()
        Task {
            do {
                result.value = .success(
                    try await callAsyncJavaScript(script, arguments: arguments, in: nil, contentWorld: .page))
            } catch { result.value = .failure(error) }
        }
        try await wait(for: "the result of “\(script)”", at: place) { result.value != nil }
        return try result.value?.get() ?? nil
    }

    /// Asks WebKit and not the page. A script that meets the change to another page may never get an answer.
    func waitUntilLoaded(at place: SourceLocation = #_sourceLocation) async throws {
        try await wait(for: "the end of the load", at: place) { url != nil && !isLoading }
    }

    /// It runs a little later than that. Now the page stays, so it can be asked.
    func waitUntilItsScriptRan(at place: SourceLocation = #_sourceLocation) async throws {
        try await waitUntilLoaded(at: place)
        try await wait(for: "the script", at: place) {
            try await run("return typeof window.start") as? String == "function"
        }
    }

    /// The answer, or `letGo`.
    func ask(_ name: String, _ body: [String: String] = [:]) async throws -> JSON {
        JSON(try await run("return await endOf(name, body)", ["name": name, "body": body]) as Any)
    }

    /// The answer to the last `review`, or `letGo`.
    func outcome(at place: SourceLocation = #_sourceLocation) async throws -> JSON {
        try await wait(for: "the end of the review", at: place) {
            try await run("return outcome") as? String != "waiting"
        }
        return JSON(try await run("return outcome") as Any)
    }
}

/// What WebKit brings, if it ever does.
@MainActor
final class Later<Value> {
    var value: Value?
}

/// Looks again every few milliseconds, for at most 5 seconds.
@MainActor
func wait(
    for what: String, at place: SourceLocation = #_sourceLocation, _ isThere: () async throws -> Bool
) async throws {
    let end = ContinuousClock.now + .seconds(5)
    while try await !isThere() {
        try #require(ContinuousClock.now < end, "“\(what)” didn't come in 5 seconds", sourceLocation: place)
        try await Task.sleep(for: .milliseconds(2))
    }
}

/// Its total is quantity times price.
func madeUpMarket(koi price: String = "10450", sign: String = "$") -> MarketSnapshot {
    var prices: [Symbol: Amount] = [:]
    if let koi = Symbol(rawValue: "KOI") { prices[koi] = Amount(price) }
    return MarketSnapshot(
        language: .en, format: AmountFormat(sign: sign, group: ",", decimal: ".", decimals: 0),
        orderTypes: [.market, .limit], prices: prices, total: { Amount($0.value * $1.value) })
}

/// What a page gets when the app lets go of its reply.
let letGo = JSON.text("let go")

/// A message as it stands in the spec.
func json(_ text: String) throws -> JSON { JSON(try JSONSerialization.jsonObject(with: Data(text.utf8))) }

func price(_ text: String) throws -> JSON {
    try json(#"{ "v": 1, "ok": true, "body": { "symbol": "KOI", "price": "\#(text)" } }"#)
}

func symbol(_ text: String) throws -> Symbol { try #require(Symbol(rawValue: text)) }

func amount(_ text: String) throws -> Amount { try #require(Amount(text)) }
