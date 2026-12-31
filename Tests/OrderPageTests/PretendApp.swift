import BridgeContract
import OrderPage
import WebKit

/// The app as the page sees it: it serves the files, reads each message with the contract and answers.
@MainActor
final class PretendApp: NSObject {
    typealias Reply = @MainActor @Sendable (Any?, String?) -> Void

    private let session: Session
    private var openReview: Reply?

    private(set) var requests: [Request] = []
    private(set) var unreadable: [BridgeError] = []
    /// Is given once, instead of the usual answer.
    var nextAnswer: Answer?
    var price: Amount

    init(session: Session) {
        self.session = session
        price = session.price
    }

    var orders: [Order] {
        requests.compactMap { if case .orderReview(let order) = $0 { order } else { nil } }
    }

    /// The person has decided on the sheet.
    func endReview(_ answer: Answer) {
        openReview?(answer.json.object, nil)
        openReview = nil
    }

    private func answer(_ request: Request, _ reply: @escaping Reply) {
        requests.append(request)
        let given = nextAnswer
        nextAnswer = nil
        switch request {
        case _ where given != nil: reply(given?.json.object, nil)
        case .sessionStart: reply(Answer.session(session).json.object, nil)
        case .priceRead(let symbol): reply(Answer.price(symbol, price).json.object, nil)
        case .orderReview: openReview = reply
        case .pageClose: reply(Answer.closed.json.object, nil)
        }
    }
}

extension PretendApp: WKScriptMessageHandlerWithReply {
    func userContentController(
        _ controller: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping Reply
    ) {
        do throws(BridgeError) {
            answer(try Request(JSON(message.body)), replyHandler)
        } catch {
            unreadable.append(error)
            replyHandler(Answer.refused(error).json.object, nil)
        }
    }
}

extension PretendApp: WKURLSchemeHandler {
    private static let types = ["html": "text/html", "css": "text/css", "js": "text/javascript"]

    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        do {
            guard let url = task.request.url, let type = PretendApp.types[url.pathExtension] else {
                throw URLError(.unsupportedURL)
            }
            let content = try Data(contentsOf: OrderPage.folder.appending(path: url.path()))
            task.didReceive(URLResponse(
                url: url, mimeType: type, expectedContentLength: content.count, textEncodingName: "utf-8"))
            task.didReceive(content)
            task.didFinish()
        } catch {
            task.didFailWithError(error)
        }
    }

    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}
}
