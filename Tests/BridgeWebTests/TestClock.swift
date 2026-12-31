import Synchronization

/// Stands still until the test moves it.
final class TestClock: Clock {
    struct Instant: InstantProtocol {
        var time = Duration.zero

        func advanced(by duration: Duration) -> Instant { Instant(time: time + duration) }
        func duration(to other: Instant) -> Duration { other.time - time }
        static func < (left: Instant, right: Instant) -> Bool { left.time < right.time }
    }

    private let current = Mutex(Instant())
    private let sleeping = Mutex(0)

    var now: Instant { current.withLock { $0 } }
    var minimumResolution: Duration { .zero }
    var sleepers: Int { sleeping.withLock { $0 } }

    func advance(by duration: Duration) {
        current.withLock { $0 = $0.advanced(by: duration) }
    }

    /// Looks again every few milliseconds whether the test has moved the clock.
    func sleep(until deadline: Instant, tolerance: Duration?) async throws {
        sleeping.withLock { $0 += 1 }
        defer { sleeping.withLock { $0 -= 1 } }
        while now < deadline { try await Task.sleep(for: .milliseconds(2)) }
    }
}
