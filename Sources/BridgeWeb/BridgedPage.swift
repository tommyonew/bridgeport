import BridgeContract
import BridgeHost
import Foundation
import OSLog

/// The page of one screen, for as long as the screen is there. The screen holds it, and it doesn't hold the screen.
@MainActor
public final class BridgedPage {
    private let bridge: WebBridge
    private let symbol: Symbol
    private weak var screen: (any PageScreen)?
    private var load: Load?

    /// Everything that ends with its visit. It is replaced as a whole, so nothing in it can outlive the page.
    private struct Load {
        let visit: Visit
        let view: PageView
        var hasSession = false
    }

    init(of symbol: Symbol, on screen: any PageScreen, bridge: WebBridge) {
        self.symbol = symbol
        self.screen = screen
        self.bridge = bridge
    }

    /// The person tapped “Confirm” on this sheet.
    public func confirm(_ review: Review) {}

    /// The person tapped “Cancel” or swiped the sheet down.
    public func cancel(_ review: Review) {}

    /// Loads the page once more, in a new visit.
    public func tryAgain() {}

    /// The person has left the screen. An open sheet closes without an order.
    public func close() {}
}

// What WebKit reports. It belongs to a visit, and only the current one counts.
extension BridgedPage {
    func receive(_ message: Any, from sender: Sender, in visit: Visit, reply: @escaping Reply) {
        let market = bridge.market()
        carryOut(bridge.host.receive(message, from: sender, in: visit, market: market), answering: reply)
    }

    func openOutside(_ link: URL) {
        bridge.openOutside(link)
    }
}

extension BridgedPage {
    func startVisit() {
        carryOut(bridge.host.startVisit())
    }

    func send(_ event: Event) {
        guard let load, load.hasSession else { return }
        load.view.webView.callAsyncJavaScript(
            "window.bridge.receive(message)", arguments: ["message": event.json.object], in: nil, in: .page
        ) { result in
            // The next event repairs it. But it may also be a mistake of the page, and somebody has to see that.
            guard case .failure(let error) = result else { return }
            Logger().error("The page didn't take an event: \(String(describing: error))")
        }
    }

    private func carryOut(_ actions: [Action], answering reply: Reply? = nil) {
        for action in actions {
            switch action {
            case .answer(let answer):
                give(answer, to: reply)
            case .startVisit(let visit):
                start(visit)
            case .openSheet, .closeSheet, .endVisit:
                break
            }
        }
    }

    private func give(_ answer: Answer, to reply: Reply?) {
        reply?(answer.json.object, nil)
        guard case .session = answer, load?.hasSession == false else { return }
        load?.hasSession = true
        screen?.pageIsReady()
    }

    private func start(_ visit: Visit) {
        let view = bridge.takeView()
        load = Load(visit: visit, view: view)
        view.load(symbol, for: self, in: visit)
        screen?.show(view.webView)
    }
}
