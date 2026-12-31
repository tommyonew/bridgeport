import BridgeContract
import Foundation
import OrderPage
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

    /// The one page here without frames. The form is there, but nobody has drawn it, so the limit lets it through.
    @Test func theUntouchedPageOpensToo() async throws {
        let test = try TestApp(page: .untouched)
        let form = OpenForm(screen: test.app.open(try symbol("KOI")))
        try await form.waitUntilItShows("Rp10.450")
        #expect(form.screen.state.cover == loading)
        test.clock.advance(by: .seconds(1))
        try await wait(for: "the form") { form.screen.state.cover == nil }
    }

    /// Otherwise all the other tests could be about another page than the one in the app.
    @Test func thePageOfTheTestsDiffersOnlyByItsFrames() throws {
        let test = try TestApp()
        let files = try FileManager.default.subpathsOfDirectory(atPath: OrderPage.folder.path)
        #expect(try Set(FileManager.default.subpathsOfDirectory(atPath: test.folder.path)) == Set(files))
        let scriptsAndStyles = files.filter { $0.contains(".") }
        #expect(scriptsAndStyles.count > 10)
        for file in scriptsAndStyles {
            let real = try String(contentsOf: OrderPage.folder.appending(path: file), encoding: .utf8)
            let expected = file == "page/main.js" ? TestApp.frames + real : real
            #expect(try String(contentsOf: test.folder.appending(path: file), encoding: .utf8) == expected, "\(file)")
        }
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

    /// Each visit has a limit for its placeholder. One that is left over would take the words and the button away, and
    /// the screen would be empty.
    @Test func nothingHidesTheFailureAfterThePageHasEndedTwiceWhileItWasOpening() async throws {
        let test = try TestApp()
        let form = OpenForm(screen: test.app.open(try symbol("KOI")))
        try form.endWebProcess()
        #expect(form.screen.state.cover == loading)
        try form.endWebProcess()
        #expect(form.screen.state.cover == failed)
        test.clock.advance(by: .seconds(10))
        try await test.clock.letTheNewOnesLook()
        #expect(form.screen.state.cover == failed)
    }

    /// Not the first one in the list, because every page could get the price of that one by mistake.
    @Test func thePageHearsThePriceOfItsOwnCoin() async throws {
        let test = try TestApp()
        test.app.comesToFront()
        let form = try await test.openForm("TEAPOT")
        #expect(try await form.shows("Rp1.250.000"))
        try await test.movePrices()
        try await form.waitUntilItShows("Rp1.251.125")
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
