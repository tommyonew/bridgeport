import BridgeWeb
import Synchronization
import Testing

/// Stands still until the test moves it.
final class TestClock: Clock {
    struct Instant: InstantProtocol {
        var time = Duration.zero

        func advanced(by duration: Duration) -> Instant { Instant(time: time + duration) }
        func duration(to other: Instant) -> Duration { other.time - time }
        static func < (left: Instant, right: Instant) -> Bool { left.time < right.time }
    }

    private struct State {
        var now = Instant()
        var sleepers = 0
        var looks = 0
    }

    private let state = Mutex(State())

    var now: Instant { state.withLock { $0.now } }
    var minimumResolution: Duration { .zero }
    var sleepers: Int { state.withLock { $0.sleepers } }

    func advance(by duration: Duration) {
        state.withLock { $0.now = $0.now.advanced(by: duration) }
    }

    /// Looks again every few milliseconds whether the test has moved the clock.
    func sleep(until deadline: Instant, tolerance: Duration?) async throws {
        state.withLock { $0.sleepers += 1 }
        defer { state.withLock { $0.sleepers -= 1 } }
        while !isOver(deadline) { try await Task.sleep(for: .milliseconds(2)) }
    }

    private func isOver(_ deadline: Instant) -> Bool {
        state.withLock {
            $0.looks += 1
            return $0.now >= deadline
        }
    }

    /// Comes back when everything that has just begun to wait has looked at the clock, and has rung if its time was
    /// over. The main actor takes the tasks in their order, and this one is the last.
    @MainActor func letTheNewOnesLook() async throws {
        try await ring(after: .zero) {}.value
    }

    /// Comes back when the only one that sleeps has seen the new time and sleeps on.
    @MainActor func letTheSleeperLook() async throws {
        try await wait(for: "one that sleeps") { sleepers == 1 }
        let looks = state.withLock { $0.looks }
        while state.withLock({ $0.sleepers > 0 && $0.looks < looks + 2 }) {
            try await Task.sleep(for: .milliseconds(2))
        }
    }
}
