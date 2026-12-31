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

    init(
        _ symbol: Symbol, _ wording: Wording, _ bridge: WebBridge, clock: any Clock<Duration>,
        onReady: @escaping () -> Void
    ) {
        self.symbol = symbol
        self.wording = wording
        self.bridge = bridge
        self.clock = clock
        self.onReady = onReady
        title = ""
        state = State()
    }

    func open() {
    }

    /// The person has left the screen.
    func close() {
    }

    func tryAgain() {
    }
}

extension OrderScreen: PageScreen {
    func show(_ page: NativeView) {}
    func pageIsReady() {}
    func openSheet(_ review: Review) {}
    func closeSheet() {}
    func pageEnded(_ ending: Ending) {}
}
