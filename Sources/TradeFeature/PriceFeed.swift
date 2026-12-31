import Markets

/// Moves the prices once a second, and never faster than the clock says.
@MainActor
final class PriceFeed {
    private(set) var prices: Prices
    var onMove: () -> Void = {}
    private let clock: any Clock<Duration>

    init(_ prices: Prices, clock: any Clock<Duration>) {
        self.prices = prices
        self.clock = clock
    }

    /// Takes the place of a move that is still to come, or two calls would double the speed.
    func start() {
    }

    func stop() {
    }
}

extension Clock where Duration == Swift.Duration {
    /// The end is fixed at once, not when the task gets its turn. Whoever cancels the task stops the ringing, also when
    /// the time was just over.
    @MainActor
    func ring(after wait: Duration, _ action: @escaping @MainActor () -> Void) -> Task<Void, any Error> {
        Task {}
    }
}
