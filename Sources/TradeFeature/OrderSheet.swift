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

/// What the person confirms, from top to bottom. All of it comes from the app, and nothing from the page.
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
        self.init(title: "", lines: [], notices: [], confirm: "", cancel: "")
    }
}
