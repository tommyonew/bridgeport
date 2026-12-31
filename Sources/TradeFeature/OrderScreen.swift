import BridgeContract
import BridgeHost
import BridgeWeb
import Markets

/// Decides what stands on the order screen and what a tap on it does. UIKit only copies it.
@MainActor
final class OrderScreen {
    struct State: Equatable {
        var page: NativeView?
        /// Lies over the page until it can be used, or stands in its place.
        var cover: Cover?
        /// An order that the page has forgotten, because it was loaded again or has ended.
        var confirmedOrder: String?
        var sheet: OrderSheet?
        /// The person is to be back in the list.
        var isOver = false
    }

    struct Cover: Equatable {
        let text: String
        /// Nil while the form is still opening.
        let tryAgain: String?
    }

    /// The page gives up after three seconds and says so itself. Then nothing may hide it.
    private static let longestCover: Duration = .seconds(3)

    let symbol: Symbol
    let title: String
    var onChange: () -> Void = {}
    private(set) var state: State {
        didSet { if state != oldValue { onChange() } }
    }
    private let wording: Wording
    private let bridge: WebBridge
    private let clock: any Clock<Duration>
    private let onReady: () -> Void
    private var page: BridgedPage?
    private var endOfCover: Task<Void, any Error>?
    /// Forgotten when the next sheet opens. Otherwise a person could take that order for the confirmed one.
    private var lastConfirmed: Review?

    init(
        _ symbol: Symbol, _ wording: Wording, _ bridge: WebBridge, clock: any Clock<Duration>,
        onReady: @escaping () -> Void
    ) {
        self.symbol = symbol
        self.wording = wording
        self.bridge = bridge
        self.clock = clock
        self.onReady = onReady
        title = wording(.formTitle)
        state = State(cover: Cover(text: wording(.formLoading), tryAgain: nil))
    }

    func open() {
        page = bridge.open(symbol, on: self)
    }

    /// The person has left the screen.
    func close() {
        endOfCover?.cancel()
        page?.close()
        page = nil
    }

    func tryAgain() {
        page?.tryAgain()
    }

    /// A second tap finds no sheet any more, and neither does a tap on one that the app has just closed.
    func confirm(_ sheet: OrderSheet) {
        guard state.sheet == sheet else { return }
        lastConfirmed = sheet.review
        state.sheet = nil
        sheet.page.confirm(sheet.review)
    }

    func cancel(_ sheet: OrderSheet) {
        guard state.sheet == sheet else { return }
        state.sheet = nil
        sheet.page.cancel(sheet.review)
    }

    /// It has left the screen. If nobody has decided yet, the person swiped it down, and that means “Cancel”.
    func sheetIsGone(_ sheet: OrderSheet) {
        cancel(sheet)
    }

    /// Looks for the order first, because a tap on “Confirm” may have come too late.
    private var confirmedOrder: String? {
        guard let review = lastConfirmed, bridge.orders[review.order.id] == review else { return nil }
        let quantity = wording.quantity(review.order.quantity, of: review.order.symbol)
        return """
            \(wording(.orderConfirmed))
            \(wording.side(review.order.side)): \(quantity)
            \(wording(.total)): \(wording.money(review.total))
            """
    }
}

extension OrderScreen: PageScreen {
    func show(_ page: NativeView) {
        state = State(
            page: page, cover: Cover(text: wording(.formLoading), tryAgain: nil), confirmedOrder: confirmedOrder)
        endOfCover?.cancel()
        endOfCover = clock.ring(after: OrderScreen.longestCover) { [weak self] in self?.state.cover = nil }
    }

    func pageIsReady() {
        endOfCover?.cancel()
        state.cover = nil
        onReady()
    }

    func openSheet(_ review: Review) {
        guard let page else { return }
        lastConfirmed = nil
        var next = state
        next.confirmedOrder = nil
        next.sheet = OrderSheet(review: review, content: SheetContent(review, wording), page: page)
        state = next
    }

    func closeSheet() {
        state.sheet = nil
    }

    func pageEnded(_ ending: Ending) {
        endOfCover?.cancel()
        switch ending {
        case .closed:
            state = State(isOver: true)
        case .failed:
            state = State(
                cover: Cover(text: wording(.formFailed), tryAgain: wording(.tryAgain)), confirmedOrder: confirmedOrder)
        }
    }
}
