import BridgeContract
import Foundation
import Testing
import WebKit

extension WebViewTests {
    /// WebKit reports port 0 for our own address, or the page would be a stranger here.
    @Test func aRealPageGetsAnAnswer() async throws {
        let app = try TestApp()
        let webView = try await app.open()
        #expect(webView.url?.absoluteString == "bridge-page://order/index.html?symbol=KOI")
        #expect(try await JSON(webView.run("return session") as Any) == json(
            """
            { "v": 1, "ok": true, "body": {
              "language": "en", "format": { "sign": "$", "group": ",", "decimal": ".", "decimals": 0 },
              "orderTypes": ["market", "limit"], "price": "10450" } }
            """))
        app.world.price = "10475"
        #expect(try await webView.ask("price.read", ["symbol": "KOI"]) == price("10475"))
        try await webView.run("await start()")
        #expect(app.screen.steps == [.show, .ready])
        #expect(try await webView.ask("wallet.read") == json(#"{ "v": 1, "ok": false, "error": "unknown_message" }"#))
    }

    /// The frame has the address of our own page. What it asks for would close the page, and its reload is not one of
    /// the page.
    @Test func aFrameGetsNotAllowed() async throws {
        let app = try TestApp()
        let webView = try await app.open()
        let answer = try await webView.run(
            """
            window.frame = document.body.appendChild(document.createElement("iframe"));
            const { bridge } = frame.contentWindow.webkit.messageHandlers;
            return await bridge.postMessage({ v: 1, name: "page.close", body: {} });
            """)
        #expect(try JSON(answer as Any) == json(#"{ "v": 1, "ok": false, "error": "not_allowed" }"#))
        try await webView.run("frame.contentWindow.location.reload(); await new Promise((ring) => setTimeout(ring, 20))")
        #expect(try await webView.ask("price.read", ["symbol": "KOI"]) == price("10450"))
        #expect(app.screen.steps == [.show, .ready])
    }

    /// Another page in the place of ours. That only works because this test takes away what decides about loads. The
    /// first three differ from our own address in one part each: the scheme, the host or the port.
    @Test(arguments: [
        "https://order/", "bridge-page://other/", "bridge-page://order:80/", "file:///order/", "about:blank",
    ])
    func aStrangerInTheMainFrameGetsNotAllowed(address: String) async throws {
        let app = try TestApp()
        let webView = try await app.open()
        webView.navigationDelegate = nil
        try await webView.show("ours", from: "bridge-page://order/")
        #expect(try await webView.askAsStranger("price.read", ["symbol": "KOI"]) == price("10450"))
        try await webView.show("a stranger", from: address)
        for (name, body) in [("session.start", ["symbol": "KOI"]), ("order.review", order), ("page.close", [:])] {
            let answer = try await webView.askAsStranger(name, body)
            #expect(try answer == json(#"{ "v": 1, "ok": false, "error": "not_allowed" }"#), "\(name)")
        }
        #expect(app.screen.steps == [.show, .ready])
    }

    @Test func aTextWithQuotesArrivesUnchanged() async throws {
        let text = "\"'`</script>\\n${1 + 1}\n\u{2028}\u{0}😀"
        let app = try TestApp()
        app.world.sign = text
        let webView = try await app.open()
        #expect(try await webView.run("return session.body.format.sign") as? String == text)
    }

    @Test func anEventOnlyReachesAPageThatHasItsSession() async throws {
        let app = try TestApp(folder: PageFolder(start: "window.isLoaded = true;"))
        let koi = try symbol("KOI")
        app.bridge.send(.appActive(true))
        let page = app.bridge.open(koi, on: app.screen)
        let webView = try #require(app.screen.webView)
        try await wait(for: "the page") { try await webView.run("return window.isLoaded") as? Bool == true }
        app.bridge.send(.priceChanged(koi, try amount("1")))
        try await webView.run("await start()")
        app.bridge.send(.priceChanged(koi, try amount("10475")))
        app.bridge.send(.appActive(false))
        try await wait(for: "the events") { try await webView.run("return events.length") as? Int ?? 0 >= 2 }
        #expect(try await JSON(webView.run("return events") as Any) == .list([
            json(#"{ "v": 1, "name": "price.changed", "body": { "symbol": "KOI", "price": "10475" } }"#),
            json(#"{ "v": 1, "name": "app.active", "body": { "active": false } }"#),
        ]))
        page.close()
    }

    /// Texts stay texts, also when they look like numbers, and a switch stays a switch.
    @Test func anEventArrivesWithExactlyItsContents() async throws {
        let app = try TestApp()
        let webView = try await app.open()
        app.bridge.send(.priceChanged(try symbol("KOI"), try amount("10450.5")))
        app.bridge.send(.appActive(true))
        try await wait(for: "the events") { try await webView.run("return events.length") as? Int == 2 }
        #expect(try await JSON(webView.run("return events[0]") as Any) == json(
            #"{ "v": 1, "name": "price.changed", "body": { "symbol": "KOI", "price": "10450.5" } }"#))
        #expect(try await JSON(webView.run("return events[1]") as Any) == json(
            #"{ "v": 1, "name": "app.active", "body": { "active": true } }"#))
    }

    /// The names come from WebKit and say which rule has stopped something. Without them, a missing network would look
    /// just the same.
    @Test func theInternetIsBlocked() async throws {
        let app = try TestApp()
        let webView = try await app.open()
        try await webView.run(
            """
            window.blocked = [];
            addEventListener("securitypolicyviolation", (event) => blocked.push(event.effectiveDirective));
            const address = "https://example.invalid/";
            fetch(address).catch(() => {});
            for (const [tag, name] of [["img", "src"], ["script", "src"], ["link", "href"], ["iframe", "src"]]) {
              const element = document.createElement(tag);
              element.rel = "stylesheet";
              element[name] = address;
              document.body.append(element);
            }
            """)
        try await wait(for: "five refusals") { try await webView.run("return blocked.length") as? Int == 5 }
        #expect(try await webView.run("return blocked.sort()") as? [String] == [
            "connect-src", "frame-src", "img-src", "script-src-elem", "style-src-elem",
        ])
        #expect(try await webView.run("return window.inline") == nil)
    }
}

extension WKWebView {
    fileprivate func show(_ text: String, from address: String) async throws {
        loadHTMLString("<p>\(text)", baseURL: URL(string: address))
        // For some addresses WebKit starts another web process, and a script that meets this change fails.
        try await wait(for: text) { (try? await run("return document.body?.innerText.trim()")) as? String == text }
    }

    /// Without the script of our own page.
    fileprivate func askAsStranger(_ name: String, _ body: [String: String]) async throws -> JSON {
        let message: [String: Any] = ["v": 1, "name": name, "body": body]
        let answer = try await run(
            "return await webkit.messageHandlers.bridge.postMessage(message)", ["message": message])
        return JSON(answer as Any)
    }
}
