import BridgeContract
import Testing
import WebKit

/// The built page in a real web view.
@MainActor
struct OpenPage {
    enum Fault: Error, Equatable {
        case noAnswer
        case unreachable(String, because: String)
    }

    let app: PretendApp
    let webView: WKWebView
    /// How long the page may take for an answer, and a test for its patience.
    var limit = Duration.seconds(5)

    /// The languages are those of the phone, best first.
    init(session: Session, width: Double = 390, languages: [String] = ["en"], runsScripts: Bool = true) throws {
        app = PretendApp(session: session)
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = runsScripts
        configuration.setURLSchemeHandler(app, forURLScheme: "bridge-page")
        configuration.userContentController.addScriptMessageHandler(app, contentWorld: .page, name: "bridge")
        configuration.userContentController.addUserScript(WKUserScript(
            source: "Object.defineProperty(navigator, 'languages', { value: \(languages) });",
            injectionTime: .atDocumentStart, forMainFrameOnly: true))
        webView = WKWebView(frame: CGRect(x: 0, y: 0, width: width, height: 800), configuration: configuration)
        webView.load(URLRequest(url: try #require(URL(string: "bridge-page://order/index.html?symbol=KOI"))))
    }

    /// Values go to the page as arguments and never into the text of the script.
    @discardableResult
    func run(_ script: String, _ arguments: [String: Any] = [:]) async throws -> Any? {
        let call = Call()
        webView.callAsyncJavaScript(script, arguments: arguments, in: nil, in: .page) { call.result = $0 }
        let end = ContinuousClock.now + limit
        while ContinuousClock.now < end {
            if let result = call.result { return try result.get() }
            try await Task.sleep(for: .milliseconds(1))
        }
        throw Fault.noAnswer
    }

    /// WebKit waits for a promise of the page without end. So a test looks for the result instead of awaiting it.
    private final class Call {
        var result: Result<Any, any Error>?
    }

    func send(_ event: Event) async throws {
        try await run("window.bridge.receive(message)", ["message": event.json.object])
    }

    /// Taps in the middle of a control, and fails where a person couldn't.
    func tap(_ id: String) async throws {
        let obstacle = try await run(
            """
            const control = document.getElementById(id);
            control.scrollIntoView({ block: "center" });
            const { left, top, width, height } = control.getBoundingClientRect();
            if (!control.checkVisibility({ opacityProperty: true, visibilityProperty: true })) return "hidden";
            if (width === 0 || height === 0) return "without a size";
            if (control.matches(":disabled")) return "switched off";
            const hit = document.elementFromPoint(left + width / 2, top + height / 2);
            if (!control.contains(hit)) return `covered by ${hit?.id || hit?.tagName}`;
            hit.click();
            """, ["id": id])
        if let obstacle = obstacle as? String { throw Fault.unreachable(id, because: obstacle) }
    }

    /// Types as a keyboard does, over the text that is there, and leaves the field unless the person stays in it.
    func type(_ text: String, into id: String, staying: Bool = false) async throws {
        try await tap(id)
        try await run(
            """
            const field = document.getElementById(id);
            field.focus();
            field.value = text;
            for (const name of events) field.dispatchEvent(new Event(name, { bubbles: true }));
            """, ["id": id, "text": text, "events": staying ? ["input"] : ["input", "change"]])
    }

    func value(of id: String) async throws -> String? {
        try await run("return document.getElementById(id).value", ["id": id]) as? String
    }

    func attribute(_ name: String, of id: String) async throws -> String? {
        try await run("return document.getElementById(id).getAttribute(name)", ["id": id, "name": name]) as? String
    }

    /// What VoiceOver reads after the name and the value of a field.
    func description(of id: String) async throws -> String? {
        try await run(
            """
            const parts = document.getElementById(id).getAttribute("aria-describedby")?.split(" ") ?? [];
            return parts.map((part) => document.getElementById(part).textContent).join(" ").trim();
            """, ["id": id]) as? String
    }

    /// One value of the style, for each element that the selector finds.
    func look(_ property: String, of selector: String) async throws -> [String]? {
        try await run(
            "return [...document.querySelectorAll(selector)].map((element) => getComputedStyle(element)[property])",
            ["selector": selector, "property": property]) as? [String]
    }

    /// The choices that are marked, for the eye and for VoiceOver.
    func marked() async throws -> [String]? {
        try await run("return [...document.querySelectorAll(':checked')].map((choice) => choice.id)") as? [String]
    }

    func language() async throws -> String? {
        try await run("return document.documentElement.lang") as? String
    }

    func isSwitchedOff(_ id: String) async throws -> Bool {
        try await run("return document.getElementById(id).matches(':disabled')", ["id": id]) as? Bool == true
    }

    /// Leaves it open whether an order is placed, and then the app refuses the next one.
    func reviewWithDoubt() async throws {
        app.loseNext()
        try await review()
        app.refuseNext(.badBody)
        try await review()
    }

    /// Names what is wider than the screen, and every control that is too low for a finger.
    func layoutFaults() async throws -> [String]? {
        try await run(
            """
            const seen = [...document.body.querySelectorAll("*")].filter((element) => element.checkVisibility());
            const isTooWide = (element) => {
              const content = document.createRange();
              content.selectNodeContents(element);
              return [element, content].some((part) => {
                const { left, right } = part.getBoundingClientRect();
                return left < -0.5 || right > innerWidth + 0.5;
              });
            };
            const isTooLow = (element) => element.matches("button, input")
              && element.getBoundingClientRect().height < 44;
            return [
              ...seen.filter(isTooWide).map((element) => `${element.id || element.tagName} is too wide`),
              ...seen.filter(isTooLow).map((element) => `${element.id || element.tagName} is too low`),
              ...(document.documentElement.scrollWidth > innerWidth ? ["the page scrolls sideways"] : []),
            ];
            """) as? [String]
    }

    /// The part of the page where the person goes on.
    func focus() async throws -> String? {
        try await run("return document.activeElement.id") as? String
    }

    /// Taps “Review order” and waits until the page has the answer.
    func review() async throws {
        let count = app.orders.count
        try await tap("review")
        try await wait(for: "the end of the review") {
            let isOver = try await !isSwitchedOff("quantity")
            return app.orders.count > count && isOver
        }
    }

    func waitUntilItShows(_ text: String, at place: SourceLocation = #_sourceLocation) async throws {
        try await wait(for: text, at: place) { try await shows(text) }
    }

    /// Compares all that can be read, so nothing is missing and nothing is too much.
    func expectLines(_ expected: [String], at place: SourceLocation = #_sourceLocation) async throws {
        let shown = try await lines()
        #expect(shown == expected, sourceLocation: place)
    }

    func shows(_ text: String) async throws -> Bool {
        try await lines().joined(separator: "\n").contains(text)
    }

    /// All that a person can read on the page, line by line, but not what stands in the text fields.
    func lines() async throws -> [String] {
        let shown = try await run("return document.body?.innerText ?? ''") as? String ?? ""
        return shown.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    /// Looks again every few milliseconds until the limit.
    func wait(
        for what: String, at place: SourceLocation = #_sourceLocation, _ isThere: () async throws -> Bool
    ) async throws {
        let end = ContinuousClock.now + limit
        while try await !isThere() {
            try #require(ContinuousClock.now < end, "“\(what)” didn't come in \(limit)", sourceLocation: place)
            try await Task.sleep(for: .milliseconds(5))
        }
    }
}
