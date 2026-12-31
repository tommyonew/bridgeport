import Foundation
import Testing
import WebKit

extension WebViewTests {
    @Test(arguments: ["help", "window"])
    func anotherAddressOpensOutside(link: String) async throws {
        let app = try TestApp()
        let webView = try await app.open()
        try await app.screen.tap(link)
        try await wait(for: "the link outside") { !app.world.opened.isEmpty }
        #expect(app.world.opened == ["https://example.invalid/\(link)"])
        try await expectSamePage(app, webView)

        // One tap opens it once. The tap at the end shows that the script has had its turn.
        try await webView.run("document.getElementById(id).click()", ["id": link])
        try await app.screen.tap("last")
        try await wait(for: "the last link") { app.world.opened.last == "https://example.invalid/last" }
        #expect(app.world.opened.count == 2)
    }

    /// The person has seen another address than the one that would open.
    @Test func aLinkThatChangesUnderTheFingerOpensNothing() async throws {
        let app = try TestApp()
        let webView = try await app.open()
        try await webView.run(
            """
            const change = ({ currentTarget }) => { currentTarget.href = "https://example.invalid/elsewhere" };
            document.getElementById("help").addEventListener("click", change);
            """)
        try await app.screen.tap("help")
        try await app.screen.tap("last")
        try await wait(for: "the last link") { !app.world.opened.isEmpty }
        #expect(app.world.opened == ["https://example.invalid/last"])
        // On iOS, a long press would load the address in a preview.
        #expect(!webView.allowsLinkPreview)
    }

    /// The tap at the end shows that the way outside is open, and that nothing else has taken it before.
    @Test(arguments: [
        "document.getElementById('help').click()", "location.href = 'https://example.invalid/help'",
        "window.open('https://example.invalid/help')", "location.href = 'about:blank'",
        "location.href = 'data:text/html,x'", "location.href = 'bridge-page://order/page/main.js'",
        "location.hash = 'here'",
        """
        const form = document.body.appendChild(document.createElement("form"));
        Object.assign(form, { method: "post", action: "https://example.invalid/help" }).submit();
        """,
    ])
    func aScriptLeadsNowhere(script: String) async throws {
        let app = try TestApp()
        let webView = try await app.open()
        try await webView.run(script)
        try await app.screen.tap("last")
        try await wait(for: "the last link") { !app.world.opened.isEmpty }
        #expect(app.world.opened == ["https://example.invalid/last"])
        try await expectSamePage(app, webView)
    }

    @Test(arguments: ["unsafe", "mail", "file"])
    func aTapOpensOnlyASafeAddressAndNoFile(link: String) async throws {
        let app = try TestApp()
        let webView = try await app.open()
        try await app.screen.tap(link)
        try await app.screen.tap("last")
        try await wait(for: "the last link") { !app.world.opened.isEmpty }
        #expect(app.world.opened == ["https://example.invalid/last"])
        try await expectSamePage(app, webView)
    }

    /// WebKit answers as if the person had tapped “Cancel”.
    @Test func aDialogGetsNothing() async throws {
        let app = try TestApp()
        let webView = try await app.open()
        let answers = try await webView.run("return [alert('?') === undefined, confirm('?'), prompt('?') === null]")
        #expect(answers as? [Bool] == [true, false, true])
        #expect(try await webView.run("return window.open('') === null") as? Bool == true)
    }

    /// Without a camera and a reason in the app, WebKit doesn't get as far as this question. So the test asks it.
    @Test func cameraAndMicrophoneAreDenied() async throws {
        let app = try TestApp()
        let webView = try await app.open()
        let delegate = try #require(webView.uiDelegate)
        let probe = FrameProbe()
        webView.configuration.userContentController.add(probe, name: "probe")
        try await webView.run("webkit.messageHandlers.probe.postMessage(null)")
        try await wait(for: "the frame") { probe.frame != nil }
        let frame = try #require(probe.frame)
        for type in [WKMediaCaptureType.camera, .microphone, .cameraAndMicrophone] {
            let decision = Later<WKPermissionDecision>()
            delegate.webView?(
                webView, requestMediaCapturePermissionFor: frame.securityOrigin, initiatedByFrame: frame, type: type
            ) { decision.value = $0 }
            try await wait(for: "the decision") { decision.value != nil }
            #expect(decision.value == .deny)
        }
    }

    private func expectSamePage(
        _ app: TestApp, _ webView: WKWebView, at place: SourceLocation = #_sourceLocation
    ) async throws {
        #expect(app.screen.steps == [.show, .ready], sourceLocation: place)
        #expect(webView.url?.absoluteString == "bridge-page://order/index.html?symbol=KOI", sourceLocation: place)
        #expect(try await webView.ask("price.read", ["symbol": "KOI"]) == price("10450"), sourceLocation: place)
    }
}

/// WebKit makes a frame and its address only for a real page.
private final class FrameProbe: NSObject, WKScriptMessageHandler {
    private(set) var frame: WKFrameInfo?

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        frame = message.frameInfo
    }
}
