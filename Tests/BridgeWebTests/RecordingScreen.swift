import AppKit
import BridgeHost
import BridgeWeb
import Testing
import WebKit

/// Writes down what the bridge tells a screen. It holds only the view that is shown, as a real screen does.
@MainActor
final class RecordingScreen: PageScreen {
    enum Step: Equatable {
        case show, ready, openSheet(Review), closeSheet, ended(Ending)
    }

    private(set) var steps: [Step] = []
    private(set) weak var webView: WKWebView?
    /// For the test that nobody holds anybody for too long.
    var page: BridgedPage?
    /// Never on the screen of the Mac. But a view needs a window, or it doesn't take a click.
    private let window = NSWindow(
        contentRect: RecordingScreen.size, styleMask: .borderless, backing: .buffered, defer: true)
    private let content = NSView(frame: RecordingScreen.size)
    private static let size = CGRect(x: 0, y: 0, width: 400, height: 800)

    init() {
        window.isReleasedWhenClosed = false
        window.contentView = content
    }

    var sheets: [Review] {
        steps.compactMap { if case .openSheet(let review) = $0 { review } else { nil } }
    }

    var shownViews: Int { content.subviews.count }

    func show(_ page: NativeView) {
        steps.append(.show)
        webView = page as? WKWebView
        page.frame = content.bounds
        content.addSubview(page)
    }

    func pageIsReady() { steps.append(.ready) }

    func openSheet(_ review: Review) { steps.append(.openSheet(review)) }

    func closeSheet() { steps.append(.closeSheet) }

    func pageEnded(_ ending: Ending) { steps.append(.ended(ending)) }

    /// A real click, as a person makes it.
    func tap(_ id: String) async throws {
        let webView = try #require(webView)
        // The page learns its size a little later than the view.
        try await wait(for: "“\(id)” at its place") {
            let y = try await middle(of: id, in: webView)
            return try await webView.run("return document.elementFromPoint(20, y)?.id", ["y": y]) as? String == id
        }
        let place = CGPoint(x: 20, y: try await content.bounds.height - middle(of: id, in: webView))
        webView.mouseDown(with: try click(.leftMouseDown, at: place))
        webView.mouseUp(with: try click(.leftMouseUp, at: place))
    }

    private func middle(of id: String, in webView: WKWebView) async throws -> Double {
        let middle = try await webView.run(
            "const place = document.getElementById(id).getBoundingClientRect(); return place.top + place.height / 2",
            ["id": id])
        return try #require(middle as? Double)
    }

    private func click(_ type: NSEvent.EventType, at place: CGPoint) throws -> NSEvent {
        try #require(NSEvent.mouseEvent(
            with: type, location: place, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
    }
}
