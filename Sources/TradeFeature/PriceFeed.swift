import BridgeWeb
import Markets

/// Moves the prices once a second, and never faster than the clock says.
@MainActor
final class PriceFeed {
    private(set) var prices: Prices
    var onMove: () -> Void = {}
    private let clock: any Clock<Duration>
    private var nextMove: Task<Void, any Error>?

    init(_ prices: Prices, clock: any Clock<Duration>) {
        self.prices = prices
        self.clock = clock
    }

    /// Takes the place of a move that is still to come, or two calls would double the speed.
    func start() {
        stop()
        nextMove = clock.ring(after: .seconds(1)) { [weak self] in self?.move() }
    }

    func stop() {
        nextMove?.cancel()
    }

    /// The next second begins now. So a long pause is followed by one move, and not by all that are missing.
    private func move() {
        prices.move()
        start()
        onMove()
    }
}
