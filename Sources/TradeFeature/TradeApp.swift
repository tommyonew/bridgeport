import BridgeContract
import BridgeHost
import BridgeWeb
import Foundation
import Markets
import OrderPage

/// Everything that lives as long as the app. It makes one of these when it starts, because the bridge in it remembers
/// the confirmed orders.
@MainActor
public final class TradeApp {
    /// Comes each time when a form can be used and nothing lies over it any more.
    public var onFormReady: () -> Void = {}
    /// Whether a web view waits for the next form. Only a measurement switches it off.
    public var preparesViews = true {
        didSet { if !preparesViews { bridge.dropPreparedView() } }
    }

    let wording: Wording
    let bridge: WebBridge
    var onListChange: () -> Void = {}
    private(set) var list: PriceList {
        didSet { onListChange() }
    }
    private let feed: PriceFeed
    private let pricesMove: Bool
    private let clock: any Clock<Duration>
    private weak var openScreen: OrderScreen?

    /// - Parameters:
    ///   - word: The name of the settings that this target of the app holds.
    ///   - page: The folder with the order page. Nil stands for the one in the app.
    ///   - openOutside: Gets a link to the internet that a person has tapped on the page.
    public init(
        word: String, phone languages: [String] = Locale.preferredLanguages, seed: UInt64, pricesMove: Bool = true,
        page: URL? = nil, clock: any Clock<Duration> = ContinuousClock(),
        openOutside: @escaping @MainActor (URL) -> Void
    ) {
        guard let version = LocalVersion.named(word) else {
            fatalError("There is no local version “\(word)”. The target of the app holds this word in its settings.")
        }
        let wording = Wording(version, phone: languages)
        let feed = PriceFeed(Prices(of: version, seed: seed), clock: clock)
        self.wording = wording
        self.feed = feed
        self.pricesMove = pricesMove
        self.clock = clock
        list = PriceList(feed.prices.quotes, wording)
        bridge = WebBridge(
            folder: page ?? OrderPage.folder, market: { MarketSnapshot(feed.prices.quotes, wording) }, openOutside: openOutside,
            clock: clock)
        feed.onMove = { [weak self] in self?.pricesMoved() }
    }

    public func comesToFront() {
        if pricesMove { feed.start() }
        bridge.send(.appActive(true))
    }

    public func goesToBackground() {
        feed.stop()
        bridge.send(.appActive(false))
    }

    public func memoryIsShort() {
        bridge.dropPreparedView()
    }

    func listIsShown() {
        if preparesViews { bridge.prepareView() }
    }

    func open(_ symbol: Symbol) -> OrderScreen {
        let screen = OrderScreen(symbol, wording, bridge, clock: clock) { [weak self] in self?.onFormReady() }
        openScreen = screen
        screen.open()
        return screen
    }

    private func pricesMoved() {
        let old = list
        list = PriceList(feed.prices.quotes, wording)
        guard let symbol = openScreen?.symbol, list.changes(since: old).contains(symbol),
            let quote = feed.prices.quotes.first(where: { $0.coin.symbol == symbol })
        else { return }
        bridge.send(.priceChanged(symbol, quote.price))
    }
}

extension MarketSnapshot {
    /// The bridge doesn't know the module with the local versions, so the two meet here.
    init(_ quotes: [Quote], _ wording: Wording) {
        let version = wording.version
        self.init(
            language: wording.language, format: version.format, orderTypes: version.orderTypes,
            prices: Dictionary(uniqueKeysWithValues: quotes.map { ($0.coin.symbol, $0.price) }),
            total: { quantity, price in version.total(price: price, quantity: quantity) })
    }
}
