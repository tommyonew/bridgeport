import BridgeContract
import BridgeHost
import BridgeWeb
import Markets

/// The native sheet for one review. It holds the page that asked, so a late tap never reaches another one.
struct OrderSheet: Equatable {
    let review: Review
    let content: SheetContent
    let page: BridgedPage

    /// No two reviews are the same, also when they show the same order.
    static func == (left: OrderSheet, right: OrderSheet) -> Bool { left.review == right.review }
}

/// What the person confirms, from top to bottom: the order as the app has read and checked it, with a total that the
/// app worked out. No text of the page gets here.
struct SheetContent: Hashable {
    struct Line: Hashable {
        let label: String
        let value: String
    }

    let title: String
    let lines: [Line]
    let notices: [String]
    let confirm: String
    let cancel: String
}

extension SheetContent {
    init(_ review: Review, _ wording: Wording) {
        let order = review.order
        title = wording(.sheetTitle)
        lines = [
            Line(label: wording(.side), value: wording.side(order.side)),
            Line(label: wording(.coin), value: order.symbol.rawValue),
            Line(label: wording(.quantity), value: wording.quantity(order.quantity, of: order.symbol)),
            Line(label: wording(.price), value: wording.money(review.price)),
            Line(label: wording(.total), value: wording.money(review.total)),
        ]
        notices = wording.version.notices.map { wording($0) }
        confirm = wording(.confirm)
        cancel = wording(.cancel)
    }
}
