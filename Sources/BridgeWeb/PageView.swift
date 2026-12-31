import BridgeContract
import BridgeHost
import WebKit

/// A web view that loads the page once. The next visit gets a new one. So whatever comes out of this one belongs to a
/// single visit, and nothing that the page has stored in it is found by the next.
@MainActor
struct PageView {
    let webView: WKWebView
    let listener = PageListener()

    init(_ files: PageFiles) {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.setURLSchemeHandler(files, forURLScheme: PageFiles.scheme)
        listener.listen(to: configuration.userContentController)
        webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = listener
        webView.uiDelegate = listener
        // On iOS, a long press on a link would load its page in a preview.
        webView.allowsLinkPreview = false
    }

    /// The page can't open its form without a coin. But its document and its style don't depend on one, so they are
    /// loaded without running a script. That also starts the web process, which takes the most time.
    init(warmedUpWith files: PageFiles) {
        self.init(files)
        load(PageFiles.page)
    }

    func load(_ symbol: Symbol, for page: BridgedPage, in visit: Visit) {
        listener.report(to: page, visit)
        load(PageFiles.page.appending(queryItems: [URLQueryItem(name: "symbol", value: symbol.rawValue)]))
    }

    private func load(_ address: URL) {
        listener.address = address
        webView.load(URLRequest(url: address))
    }
}
