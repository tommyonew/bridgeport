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
        /// What became of the last tap on “Confirm”, when the page can’t say it: it was loaded again or has ended.
        var outcome: String?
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
    /// What UIKit has to do with the sheet now. It answers with `sheetIsOpen` or `sheetIsGone`.
    var onStep: (SheetTurns<OrderSheet>.Step) -> Void = { _ in }
    private(set) var state: State {
        didSet {
            guard state != oldValue else { return }
            carryOut(turns.want(state.sheet))
            onChange()
        }
    }
    private var turns = SheetTurns<OrderSheet>()
    private let wording: Wording
    private let bridge: WebBridge
    private let clock: any Clock<Duration>
    private let onReady: () -> Void
    private var page: BridgedPage?
    private var endOfCover: Task<Void, any Error>?
    /// The last one on which the person tapped “Confirm”. Forgotten when the next sheet opens. Otherwise a person could
    /// take that order for this one.
    private var lastConfirmed: Review?
    /// The app closed it before anybody had decided. A finger may already have been on the button.
    private var takenAway: OrderSheet?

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

    /// A second tap finds no sheet any more. One on a sheet that the app has just taken away places no order, and then
    /// the person has to know that.
    func confirm(_ sheet: OrderSheet) {
        if sheet == takenAway {
            lastConfirmed = sheet.review
            state.outcome = outcome
        }
        guard state.sheet == sheet else { return }
        lastConfirmed = sheet.review
        state.sheet = nil
        sheet.page.confirm(sheet.review)
    }

    func cancel(_ sheet: OrderSheet) {
        if sheet == takenAway { takenAway = nil }
        guard state.sheet == sheet else { return }
        state.sheet = nil
        sheet.page.cancel(sheet.review)
    }

    /// The person is on the way back. The sheet goes now, and not only when the way has ended.
    func isLeaving() {
        if let sheet = state.sheet { cancel(sheet) }
    }

    func sheetIsOpen(_ sheet: OrderSheet) {
        carryOut(turns.isOpen(sheet))
    }

    /// It has left the screen, or UIKit didn’t open it. If nobody has decided yet, that means “Cancel”. The turns have
    /// to know it first, or they would have it closed once more.
    func sheetIsGone(_ sheet: OrderSheet) {
        let next = turns.isGone(sheet)
        cancel(sheet)
        carryOut(next)
    }

    private func carryOut(_ step: SheetTurns<OrderSheet>.Step?) {
        if let step { onStep(step) }
    }

    /// Looks for the order first, because the tap may have come too late.
    private var outcome: String? {
        guard let review = lastConfirmed else { return nil }
        guard bridge.orders[review.order.id] == review else { return wording(.orderNotPlaced) }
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
            page: page, cover: Cover(text: wording(.formLoading), tryAgain: nil), outcome: outcome)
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
        takenAway = nil
        var next = state
        next.outcome = nil
        next.sheet = OrderSheet(review: review, content: SheetContent(review, wording), page: page)
        state = next
    }

    func closeSheet() {
        takenAway = state.sheet
        state.sheet = nil
    }

    func pageEnded(_ ending: Ending) {
        endOfCover?.cancel()
        switch ending {
        case .closed:
            state = State(isOver: true)
        case .failed:
            state = State(
                cover: Cover(text: wording(.formFailed), tryAgain: wording(.tryAgain)), outcome: outcome)
        }
    }
}
