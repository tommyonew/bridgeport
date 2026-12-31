/// The time of the app, or one that a test can move.
@MainActor
struct PageClock {
    /// How long this clock has been running.
    let now: () -> Duration
    private let clock: any Clock<Duration>

    init<Time: Clock>(_ clock: Time) where Time.Duration == Duration {
        let start = clock.now
        now = { start.duration(to: clock.now) }
        self.clock = clock
    }

    func ring(after wait: Duration, _ action: @escaping @MainActor () -> Void) -> Task<Void, any Error> {
        clock.ring(after: wait, action)
    }
}

extension Clock where Duration == Swift.Duration {
    /// The end is fixed at once, not when the task gets its turn. Whoever cancels the task stops the ringing, also when
    /// the time was just over.
    @MainActor
    package func ring(after wait: Duration, _ action: @escaping @MainActor () -> Void) -> Task<Void, any Error> {
        let end = now.advanced(by: wait)
        return Task {
            try await sleep(until: end, tolerance: nil)
            try Task.checkCancellation()
            action()
        }
    }
}
