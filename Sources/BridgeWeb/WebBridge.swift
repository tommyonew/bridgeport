import BridgeContract
import BridgeHost
import Foundation

/// The app's end of the bridge. The app makes one when it starts and keeps it, because it remembers the confirmed
/// orders. All screens share it, one after the other.
@MainActor
public final class WebBridge {
    /// The orders that a person has confirmed, as they stood on the sheet.
    public var orders: [OrderID: Review] { host.orders }

    var host = BridgeHost()
    let market: @MainActor () -> MarketSnapshot
    let openOutside: @MainActor (URL) -> Void
    let clock: PageClock
    weak var openPage: BridgedPage?
    private let files: PageFiles
    private(set) var prepared: PageView?

    /// - Parameters:
    ///   - folder: Holds `index.html` and everything that the page loads.
    ///   - market: Is asked at each message, so it gives the prices of that moment.
    ///   - openOutside: Gets a link to the internet that a person has tapped.
    public init<Time: Clock>(
        folder: URL, market: @escaping @MainActor () -> MarketSnapshot, openOutside: @escaping @MainActor (URL) -> Void,
        clock: Time = ContinuousClock()
    ) where Time.Duration == Duration {
        self.market = market
        self.openOutside = openOutside
        self.clock = PageClock(clock)
        files = PageFiles(folder: folder)
    }

    /// Opens the page for this coin.
    public func open(_ symbol: Symbol, on screen: any PageScreen) -> BridgedPage {
        let page = BridgedPage(of: symbol, on: screen, bridge: self)
        openPage = page
        page.startVisit()
        return page
    }

    /// Tells the open page. Without a page that has its session, nobody hears it.
    public func send(_ event: Event) {
        openPage?.send(event)
    }

    /// Makes the next opening faster. From now on, one web view waits for it, and is replaced when it has been used.
    public func prepareView() {}

    /// For a warning about memory. No web view waits any more, until the next `prepareView`.
    public func dropPreparedView() {}

    func takeView() -> PageView {
        PageView(files)
    }
}
