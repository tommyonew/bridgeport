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
    }

    func load(_ symbol: Symbol, for page: BridgedPage, in visit: Visit) {
        listener.report(to: page, visit)
        load(PageFiles.page.appending(queryItems: [URLQueryItem(name: "symbol", value: symbol.rawValue)]))
    }

    private func load(_ address: URL) {
        webView.load(URLRequest(url: address))
    }
}
