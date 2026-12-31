import BridgeContract
import BridgeHost
import Foundation

/// The app's end of the bridge. The app makes one when it starts and keeps it, because it remembers the confirmed
/// orders. All screens share it, one after the other.
///
/// A screen may call the bridge and its page from inside every callback. Such a call waits until the callback is over
/// and all that belongs to it is done, so its effect can't be seen before that.
@MainActor
public final class WebBridge {
    /// The orders that a person has confirmed, as they stood on the sheet.
    public var orders: [OrderID: Review] { host.orders }

    var host = BridgeHost()
    let market: @MainActor () -> MarketSnapshot
    let openOutside: @MainActor (URL) -> Void
    let clock: PageClock
    /// The only one that may do something. A second one takes the place of the first.
    weak var openPage: BridgedPage?
    private let files: PageFiles
    private(set) var prepared: PageView?
    private var keepsOnePrepared = false
    /// The first one is being carried out, the others wait.
    private var turns: [() -> Void] = []

    /// Every bridge that is still there, by the folder of its page.
    private static let bridges = NSMapTable<NSString, WebBridge>.strongToWeakObjects()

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
        // As a text, because an address with a slash at its end is another one.
        let key = files.folder.path as NSString
        // Now and then, the table leaves its bridges in the current pool, and they would stay until that is emptied.
        autoreleasepool {
            let other = Self.bridges.object(forKey: key)
            precondition(other == nil, "A second bridge wouldn't know the orders of the first.")
            Self.bridges.setObject(self, forKey: key)
        }
    }

    /// Opens the page for this coin. If another screen still has one open, that one is closed first.
    public func open(_ symbol: Symbol, on screen: any PageScreen) -> BridgedPage {
        let page = BridgedPage(of: symbol, on: screen, bridge: self)
        inTurn { [self] in
            let leftover = host.endVisit()
            openPage?.makeRoom(leftover)
            openPage = page
            page.startVisit()
        }
        return page
    }

    /// Tells the open page. Without a page that has its session, nobody hears it.
    public func send(_ event: Event) {
        inTurn { [self] in openPage?.send(event) }
    }

    /// Makes the next opening faster. From now on, one web view waits for it, and is replaced when it has been used.
    public func prepareView() {
        keepsOnePrepared = true
        if prepared?.listener.hasProcess != true { prepared = PageView(warmedUpWith: files) }
    }

    /// For a warning about memory. No web view waits any more, until the next `prepareView`.
    public func dropPreparedView() {
        keepsOnePrepared = false
        prepared = nil
    }

    /// The web process of the open page has ended. iOS may have ended the one of the waiting view too, and WebKit
    /// reports that later. So the new visit gets a new view, and another one waits as soon as its page is ready.
    func letGoOfPreparedView() {
        prepared = nil
    }

    /// One thing is carried out to its end before the next. Otherwise a call from inside a callback would start a visit
    /// in the middle of another one, and the rest of that one would take the new page away.
    func inTurn(_ turn: @escaping () -> Void) {
        turns.append(turn)
        guard turns.count == 1 else { return }
        while let next = turns.first {
            next()
            turns.removeFirst()
        }
    }

    func takeView() -> PageView {
        defer { prepared = nil }
        if let prepared, prepared.listener.hasProcess { return prepared }
        return PageView(files)
    }

    /// Not earlier, or the next page would slow this one down.
    func pageIsReady() {
        if keepsOnePrepared { prepareView() }
    }
}
