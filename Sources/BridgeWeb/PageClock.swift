/// The time of the app, or one that a test can move.
@MainActor
struct PageClock {
    /// How long this clock has been running.
    let now: () -> Duration
    private let sleep: @Sendable (_ end: Duration) async throws -> Void

    init<Time: Clock>(_ clock: Time) where Time.Duration == Duration {
        let start = clock.now
        now = { start.duration(to: clock.now) }
        sleep = { end in try await clock.sleep(until: start.advanced(by: end), tolerance: nil) }
    }

    /// The end is fixed at once, not when the task gets its turn. Whoever cancels the task stops the ringing.
    func ring(after wait: Duration, _ action: @escaping @MainActor () -> Void) -> Task<Void, any Error> {
        let end = now() + wait
        return Task {
            try await sleep(end)
            action()
        }
    }
}
