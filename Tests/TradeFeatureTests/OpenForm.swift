import Foundation
import Testing
import WebKit

@testable import TradeFeature

/// All tests with the real order page, one after the other, because each has a web process of its own.
@MainActor @Suite(.serialized, .timeLimit(.minutes(1)))
struct OrderPageScreenTests {}

extension TestApp {
    /// As a tap on the coin in the list does it.
    func openForm(_ coin: String = "KOI") async throws -> OpenForm {
        let form = OpenForm(screen: app.open(try symbol(coin)))
        try await wait(for: "the form") { form.screen.state.page != nil && form.screen.state.cover == nil }
        return form
    }
}

/// The form on its screen, and what a person does there.
@MainActor
struct OpenForm {
    let screen: OrderScreen

    func webView(at place: SourceLocation = #_sourceLocation) throws -> WKWebView {
        let webView = try #require(screen.state.page as? WKWebView, sourceLocation: place)
        webView.frame = CGRect(x: 0, y: 0, width: 390, height: 800)
        return webView
    }

    func type(_ text: String, into id: String) async throws {
        try await webView().run(
            """
            const field = document.getElementById(id);
            field.value = text;
            for (const name of ["input", "change"]) field.dispatchEvent(new Event(name, { bubbles: true }));
            """, ["id": id, "text": text])
    }

    func tap(_ id: String) async throws {
        try await webView().run("document.getElementById(id).click()", ["id": id])
    }

    func waitUntilItShows(_ text: String, at place: SourceLocation = #_sourceLocation) async throws {
        try await wait(for: text, at: place) { try await shows(text) }
    }

    func shows(_ text: String) async throws -> Bool {
        let all = try await webView().run("return document.body.innerText") as? String
        return all?.contains(text) == true
    }

    /// Taps “Review order” and waits for the native sheet.
    func review(at place: SourceLocation = #_sourceLocation) async throws -> OrderSheet {
        try await tap("review")
        return try await sheet(at: place)
    }

    func sheet(at place: SourceLocation = #_sourceLocation) async throws -> OrderSheet {
        try await wait(for: "the sheet", at: place) { screen.state.sheet != nil }
        return try #require(screen.state.sheet, sourceLocation: place)
    }

    /// Past the form, as a page with a mistake could do it.
    func askForReview(of order: [String: String]) async throws {
        try await webView().run(
            "void webkit.messageHandlers.bridge.postMessage({ v: 1, name: 'order.review', body: order })",
            ["order": order])
    }

    /// Types a quantity, reviews the order and confirms it.
    func order(_ quantity: String) async throws {
        try await type(quantity, into: "quantity")
        screen.confirm(try await review())
        try await waitUntilItShows("Pesanan dikonfirmasi.")
    }

    func endWebProcess() throws {
        let webView = try webView()
        webView.navigationDelegate?.webViewWebContentProcessDidTerminate?(webView)
    }
}

extension WKWebView {
    /// Values go to the page as arguments and never into the text of the script. WebKit may wait for the page without
    /// end, so a test looks for the result instead of awaiting it.
    @discardableResult
    func run(_ script: String, _ arguments: [String: Any] = [:]) async throws -> Any? {
        let call = Call()
        callAsyncJavaScript(script, arguments: arguments, in: nil, in: .page) { call.result = $0 }
        try await wait(for: "the result of “\(script)”") { call.result != nil }
        return try call.result?.get()
    }

    private final class Call {
        var result: Result<Any, any Error>?
    }
}
