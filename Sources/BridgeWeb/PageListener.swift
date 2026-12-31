import BridgeHost
import WebKit

/// Takes the answer to a message. WebKit allows one call at most, and rejects the promise of the page if it is let go.
typealias Reply = @MainActor @Sendable (Any?, String?) -> Void

/// Hears what WebKit says about one web view. WebKit holds it for as long as the view is there, so it holds its page
/// only weakly. Otherwise neither of them would ever go away.
@MainActor
final class PageListener: NSObject {
    /// The only address that may be loaded, and only once.
    var address: URL? {
        didSet { mayLoad = true }
    }
    /// A view without its web process stays white.
    private(set) var hasProcess = true
    private var mayLoad = false
    private weak var page: BridgedPage?
    private var visit: Visit?
    private var tappedLink: String?

    /// A script can tap on a link too, and WebKit reports both in the same way. Only `isTrusted` tells them apart. The
    /// page can't reach this script, because it runs in a world of its own.
    private static let tapReport = """
        addEventListener("click", (event) => {
          const link = event.isTrusted && event.target.closest("a[href]");
          if (link) webkit.messageHandlers.tap.postMessage(link.href);
        }, true);
        """

    func listen(to content: WKUserContentController) {
        content.addScriptMessageHandler(self, contentWorld: .page, name: "bridge")
        content.add(self, contentWorld: .defaultClient, name: "tap")
        content.addUserScript(WKUserScript(
            source: Self.tapReport, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .defaultClient))
    }

    /// Before that, the view only waits for its first visit.
    func report(to page: BridgedPage, _ visit: Visit) {
        self.page = page
        self.visit = visit
    }
}

extension PageListener: WKScriptMessageHandlerWithReply, WKScriptMessageHandler {
    func userContentController(
        _ controller: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping Reply
    ) {
        guard let page, let visit else { return }
        page.receive(message.body, from: Sender(message.frameInfo), in: visit, reply: replyHandler)
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        tappedLink = message.body as? String
    }
}

extension PageListener: WKNavigationDelegate {
    /// Every load of a document asks here first, whoever starts it. The page may load itself again, but it gets a new
    /// view for that, because this one belongs to its visit.
    func webView(
        _ webView: WKWebView, decidePolicyFor action: WKNavigationAction, preferences: WKWebpagePreferences,
        decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy, WKWebpagePreferences) -> Void
    ) {
        if action.isLoad(of: address) && mayLoad {
            mayLoad = false
            preferences.allowsContentJavaScript = page != nil
            return decisionHandler(.allow, preferences)
        }
        decisionHandler(.cancel, preferences)
        guard let page, let visit else { return }
        if action.isLoad(of: address) || action.isReload {
            page.loadsItselfAgain(in: visit)
        } else if let link = action.request.url, isTapped(link) {
            page.openOutside(link)
        }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        hasProcess = false
        guard let page, let visit else { return }
        page.webProcessEnded(in: visit)
    }

    /// One tap opens one link.
    private func isTapped(_ link: URL) -> Bool {
        defer { tappedLink = nil }
        return link.scheme == "https" && link.absoluteString == tappedLink
    }
}

/// For new windows and for `alert`, `confirm` and `prompt`, WebKit does nothing when there is no method here.
extension PageListener: WKUIDelegate {
    func webView(
        _ webView: WKWebView, decideMediaCapturePermissionsFor origin: WKSecurityOrigin, initiatedBy frame: WKFrameInfo,
        type: WKMediaCaptureType
    ) async -> WKPermissionDecision {
        .deny
    }
}

extension WKNavigationAction {
    fileprivate func isLoad(of address: URL?) -> Bool {
        targetFrame?.isMainFrame == true && request.url == address && !shouldPerformDownload
    }

    /// The page can give itself another address without a load, and then load itself again.
    fileprivate var isReload: Bool {
        navigationType == .reload && targetFrame?.isMainFrame == true
    }
}

extension Sender {
    /// Only what WebKit knows about the frame, and nothing that the page says about itself.
    @MainActor fileprivate init(_ frame: WKFrameInfo) {
        let origin = frame.securityOrigin
        self.init(scheme: origin.protocol, host: origin.host, port: origin.port, isMainFrame: frame.isMainFrame)
    }
}
