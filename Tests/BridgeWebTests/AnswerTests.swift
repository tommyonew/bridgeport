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
        #expect(try await webView.ask("session.start", ["symbol": "KOI"]) != JSON.other)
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
