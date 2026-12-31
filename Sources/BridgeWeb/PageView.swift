import BridgeContract
import BridgeHost
import WebKit

/// A web view that loads the page once. The next visit gets a new one. So whatever comes out of this one belongs to a
/// single visit, and nothing that the page has stored in it is found by the next.
final class PageView: WKWebView {
    /// As a delegate, WebKit holds it only weakly. Without it, a page that somebody still holds could load anything.
    let listener = PageListener()
    private let handlers = WKUserContentController()

    init(_ files: PageFiles) {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.setURLSchemeHandler(files, forURLScheme: PageFiles.scheme)
        configuration.userContentController = handlers
        super.init(frame: .zero, configuration: configuration)
        listener.listen(to: handlers)
        navigationDelegate = listener
        uiDelegate = listener
        // On iOS, a long press on a link would load its page in a preview.
        allowsLinkPreview = false
    }

    /// The page can't open its form without a coin. But its document and its style don't depend on one, so they are
    /// loaded without running a script. That also starts the web process.
    convenience init(warmedUpWith files: PageFiles) {
        self.init(files)
        load(PageFiles.page)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    /// Without this, WebKit would keep the handlers for good, and the listener with them.
    deinit {
        Task { @MainActor [handlers] in handlers.removeAllScriptMessageHandlers() }
    }

    func load(_ symbol: Symbol, for page: BridgedPage, in visit: Visit) {
        listener.report(to: page, visit)
        load(PageFiles.page.appending(queryItems: [URLQueryItem(name: "symbol", value: symbol.rawValue)]))
    }

    private func load(_ address: URL) {
        listener.address = address
        load(URLRequest(url: address))
    }
}
