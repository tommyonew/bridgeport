import WebKit

/// Serves the files of the page under an address of our own. So there is no server and no network.
@MainActor
final class PageFiles: NSObject {
    static let scheme = "bridge-page"
    private static let host = "order"
    private static let types = ["html": "text/html", "css": "text/css", "js": "text/javascript"]
    /// The same stands in the page itself. Here it also counts for a page that forgets it.
    private static let policy = "default-src 'none'; script-src 'self'; style-src 'self'"

    /// Where the page starts.
    static let page: URL = {
        guard let page = URL(string: "\(scheme)://\(host)/index.html") else {
            preconditionFailure("A fixed text that is an address")
        }
        return page
    }()

    let folder: URL

    init(folder: URL) {
        self.folder = folder.resolvingSymlinksInPath()
    }

    func answer(to request: URLRequest) -> (status: Int, type: String, content: Data) {
        guard request.httpMethod == "GET" else { return (405, "text/plain", Data()) }
        guard let url = request.url, let (type, content) = file(at: url) else { return (404, "text/plain", Data()) }
        return (200, type, content)
    }

    /// Only plain names lead to a file. So a path holds no `..`, no encoded sign and no hidden file.
    private func file(at address: URL) -> (type: String, content: Data)? {
        let path = address.path(percentEncoded: true)
        guard address.scheme == Self.scheme, address.host() == Self.host, address.port == nil,
            path.wholeMatch(of: /(\/[A-Za-z0-9_-]+)+\.[a-z]+/) != nil, let type = Self.types[address.pathExtension]
        else { return nil }
        let file = folder.appending(path: path).resolvingSymlinksInPath()
        guard file.path.hasPrefix(folder.path + "/"), let content = try? Data(contentsOf: file) else { return nil }
        return (type, content)
    }
}

extension PageFiles: WKURLSchemeHandler {
    /// The files are small and lie in the app, so each one is answered at once, and nothing is left to stop.
    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        let (status, type, content) = answer(to: task.request)
        let headers = ["Content-Type": "\(type); charset=utf-8", "Content-Security-Policy": Self.policy]
        guard let url = task.request.url,
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)
        else { return task.didFailWithError(URLError(.badURL)) }
        task.didReceive(response)
        task.didReceive(content)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}
}
