import BridgeContract
import Testing

@testable import TradeFeature

private let loading = OrderScreen.Cover(text: "Membuka formulir pesanan…", tryAgain: nil)
private let failed = OrderScreen.Cover(text: "Formulir pesanan gagal dibuka.", tryAgain: "Coba lagi")

/// What the person sees while the page opens, when it doesn't, and when it is gone.
extension OrderPageScreenTests {
    @Test func aPlaceholderStandsThereUntilThePageIsReady() async throws {
        let test = try TestApp()
        var readyWith: [OrderScreen.Cover?] = []
        let screen = test.app.open(try symbol("KOI"))
        test.app.onFormReady = { readyWith.append(screen.state.cover) }
        #expect(screen.title == "Pesanan baru")
        #expect(screen.state.cover == loading)
        #expect(screen.state.page != nil)
        try await wait(for: "the form") { screen.state.cover == nil }
        #expect(readyWith == [nil], "once, and with nothing over the page")
    }

    @Test func aPageThatDoesNotOpenSaysSoAndCanBeTriedAgain() async throws {
        let test = try TestApp(page: .empty)
        let screen = test.app.open(try symbol("KOI"))
        // The page itself gives up after three seconds, and what it says then has to be seen.
        test.clock.advance(by: .milliseconds(2999))
        try await Task.sleep(for: .milliseconds(20))
        #expect(screen.state.cover == loading)
        test.clock.advance(by: .milliseconds(1))
        try await wait(for: "a free page") { screen.state.cover == nil }
        #expect(screen.state.page != nil)
        test.clock.advance(by: .seconds(2))
        try await wait(for: "the end") { screen.state.cover == failed }
        #expect(screen.state.page == nil)
        screen.tryAgain()
        #expect(screen.state.cover == loading)
        #expect(screen.state.page != nil)
    }

    @Test func thePageFollowsThePriceAndThePause() async throws {
        let test = try TestApp()
        test.app.comesToFront()
        let form = try await test.openForm()
        #expect(try await form.shows("Rp10.450"))
        try await test.movePrices()
        let price = try #require(test.app.list.rows.first?.price)
        #expect(price != "Rp10.450")
        try await form.waitUntilItShows(price)
        test.app.goesToBackground()
        try await form.waitUntilItShows("Harga sedang dijeda.")
        test.app.comesToFront()
        try await wait(for: "the end of the pause") { try await !form.shows("Harga sedang dijeda.") }
    }
}
