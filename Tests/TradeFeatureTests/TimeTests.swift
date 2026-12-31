import BridgeContract
import Foundation
import Testing

@testable import BridgeWeb
@testable import TradeFeature

@MainActor @Suite(.timeLimit(.minutes(1)))
struct TimeTests {
    @Test func pricesMoveOnceASecondAndNeverFaster() async throws {
        let test = try TestApp()
        var moves = 0
        test.app.onListChange = { moves += 1 }
        for _ in 1...3 { test.app.comesToFront() }
        test.clock.advance(by: .milliseconds(999))
        try await test.clock.letTheSleeperLook()
        #expect(moves == 0)
        test.clock.advance(by: .milliseconds(1))
        try await wait(for: "the first move") { moves > 0 }
        try await test.clock.letTheSleeperLook()
        #expect(moves == 1)
        #expect(test.app.list.rows.first?.price == "Rp10.426", "one step, and not two at once")
        test.clock.advance(by: .seconds(60))
        try await wait(for: "the second move") { moves > 1 }
        try await test.clock.letTheSleeperLook()
        #expect(moves == 2, "a minute that is missing isn't made up for")
        #expect(test.app.list.rows.first?.price == "Rp10.405")
    }

    @Test func pricesStandStillUntilTheAppIsInFront() async throws {
        let test = try TestApp()
        test.clock.advance(by: .seconds(5))
        try await test.clock.letTheNewOnesLook()
        #expect(test.clock.sleepers == 0)
        #expect(test.app.list.rows.first?.price == "Rp10.450")
    }

    @Test func pricesStopWhileTheAppIsInTheBackground() async throws {
        let test = try TestApp()
        test.app.comesToFront()
        try await test.movePrices()
        test.app.goesToBackground()
        try await wait(for: "the end of all waiting") { test.clock.sleepers == 0 }
        let list = test.app.list
        test.clock.advance(by: .seconds(3600))
        try await Task.sleep(for: .milliseconds(20))
        #expect(test.clock.sleepers == 0)
        #expect(test.app.list == list)
        test.app.comesToFront()
        try await test.clock.letTheSleeperLook()
        #expect(test.app.list == list, "the next second begins when the app is back")
        try await test.movePrices()
    }

    /// The second is over, but the task hasn't had its turn yet.
    @Test func aMoveThatIsJustDueDoesNotComeInTheBackground() async throws {
        let clock = TestClock()
        var rings = 0
        let ring = clock.ring(after: .seconds(1)) { rings += 1 }
        clock.advance(by: .seconds(1))
        ring.cancel()
        _ = await ring.result
        #expect(rings == 0)
    }

    @Test func pricesCanStandStillForATest() async throws {
        let test = try TestApp(pricesMove: false)
        test.app.comesToFront()
        test.clock.advance(by: .seconds(5))
        try await test.clock.letTheNewOnesLook()
        #expect(test.clock.sleepers == 0)
        #expect(test.app.list.rows.first?.price == "Rp10.450")
    }

    @Test func oneWebViewWaitsWhileTheListIsShownUntilMemoryIsShort() throws {
        let app = try TestApp().app
        #expect(app.bridge.prepared == nil)
        app.listIsShown()
        #expect(app.bridge.prepared != nil)
        app.memoryIsShort()
        #expect(app.bridge.prepared == nil)
        app.listIsShown()
        #expect(app.bridge.prepared != nil)
        app.preparesViews = false
        #expect(app.bridge.prepared == nil)
        app.listIsShown()
        #expect(app.bridge.prepared == nil, "for the measurement without one")
    }

    @Test func aLinkOnThePageOpensOutside() throws {
        let test = try TestApp()
        let link = try #require(URL(string: "https://example.invalid/help"))
        test.app.bridge.openOutside(link)
        #expect(test.outside.links == [link])
    }

    @Test func anUnknownWordStopsTheAppWithAClearMessage() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
            await MainActor.run { _ = TradeApp(word: "atlantis", seed: 1, openOutside: { _ in }) }
        }
        let message = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
        #expect(message.contains("There is no local version “atlantis”."))
    }
}
