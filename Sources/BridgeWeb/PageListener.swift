import BridgeHost
import WebKit

/// Takes the answer to a message. WebKit allows one call at most, and rejects the promise of the page if it is let go.
typealias Reply = @MainActor @Sendable (Any?, String?) -> Void

/// Hears what WebKit says about one web view. WebKit holds it for as long as the view is there, so it holds its page
/// only weakly. Otherwise neither of them would ever go away.
@MainActor
final class PageListener: NSObject {
    private weak var page: BridgedPage?
    private var visit: Visit?

    func listen(to content: WKUserContentController) {
        content.addScriptMessageHandler(self, contentWorld: .page, name: "bridge")
    }

    func report(to page: BridgedPage, _ visit: Visit) {
        self.page = page
        self.visit = visit
    }
}

extension PageListener: WKScriptMessageHandlerWithReply {
    func userContentController(
        _ controller: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping Reply
    ) {
        guard let page, let visit else { return }
        page.receive(message.body, from: Sender(message.frameInfo), in: visit, reply: replyHandler)
    }
}

extension Sender {
    /// Only what WebKit knows about the frame, and nothing that the page says about itself.
    @MainActor fileprivate init(_ frame: WKFrameInfo) {
        let origin = frame.securityOrigin
        self.init(scheme: origin.protocol, host: origin.host, port: origin.port, isMainFrame: frame.isMainFrame)
    }
}
