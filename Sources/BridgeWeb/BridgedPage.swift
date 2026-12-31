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
        let timeToStart: Task<Void, any Error>
        var hasSession = false
        /// Of the message that opened the sheet. When it is let go, WebKit tells the page that no answer will come.
        var waitingReply: Reply?
    }

    init(of symbol: Symbol, on screen: any PageScreen, bridge: WebBridge) {
        self.symbol = symbol
        self.screen = screen
        self.bridge = bridge
    }

    /// The person tapped “Confirm” on this sheet.
    public func confirm(_ review: Review) {
        decide(bridge.host.confirm(review))
    }

    /// The person tapped “Cancel” or swiped the sheet down.
    public func cancel(_ review: Review) {
        decide(bridge.host.cancel(review))
    }

    /// Loads the page once more, in a new visit.
    public func tryAgain() {
        guard bridge.openPage === self else { return }
        startVisit()
    }

    /// The person has left the screen. An open sheet closes without an order.
    public func close() {
        guard bridge.openPage === self else { return }
        bridge.openPage = nil
        carryOut(bridge.host.endVisit())
        takeAway()
    }
}

// What WebKit and the clock report. It belongs to a visit, and only the current one counts.
extension BridgedPage {
    func receive(_ message: Any, from sender: Sender, in visit: Visit, reply: @escaping Reply) {
        let market = bridge.market()
        carryOut(bridge.host.receive(message, from: sender, in: visit, market: market), answering: reply)
    }

    func loadsItselfAgain(in visit: Visit) {
        guard load?.visit == visit else { return }
        startVisit()
    }

    func openOutside(_ link: URL) {
        bridge.openOutside(link)
    }

    func webProcessEnded(in visit: Visit) {
        carryOut(bridge.host.webProcessEnded(in: visit, at: bridge.clock.now()))
    }

    private func timeToStartIsOver(in visit: Visit) {
        carryOut(bridge.host.timeToStartIsOver(in: visit))
    }
}

extension BridgedPage {
    func startVisit() {
        carryOut(bridge.host.startVisit())
    }

    /// Another screen opens its page. The visit of this one is already over, and these actions come from its end.
    func makeRoom(_ actions: [Action]) {
        guard load != nil else { return }
        carryOut(actions + [.endVisit(.closed)])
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

    /// A late tap on an old sheet leads to no action, and then the reply for the open one has to stay.
    private func decide(_ actions: [Action]) {
        guard !actions.isEmpty else { return }
        let reply = load?.waitingReply
        load?.waitingReply = nil
        carryOut(actions, answering: reply)
    }

    private func carryOut(_ actions: [Action], answering reply: Reply? = nil) {
        for action in actions {
            switch action {
            case .answer(let answer):
                give(answer, to: reply)
            case .openSheet(let review):
                load?.waitingReply = reply
                screen?.openSheet(review)
            case .closeSheet:
                screen?.closeSheet()
            case .startVisit(let visit):
                start(visit)
            case .endVisit(let ending):
                takeAway()
                screen?.pageEnded(ending)
            }
        }
    }

    private func give(_ answer: Answer, to reply: Reply?) {
        reply?(answer.json.object, nil)
        guard case .session = answer, load?.hasSession == false else { return }
        load?.hasSession = true
        screen?.pageIsReady()
        bridge.pageIsReady()
    }

    private func start(_ visit: Visit) {
        takeAway()
        let view = bridge.takeView()
        let timeToStart = bridge.clock.ring(after: BridgeHost.timeToStart) { [weak self] in
            self?.timeToStartIsOver(in: visit)
        }
        load = Load(visit: visit, view: view, timeToStart: timeToStart)
        view.load(symbol, for: self, in: visit)
        screen?.show(view.webView)
    }

    private func takeAway() {
        load?.timeToStart.cancel()
        load?.view.webView.removeFromSuperview()
        load = nil
    }
}
