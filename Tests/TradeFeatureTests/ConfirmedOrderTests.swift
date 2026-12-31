import Testing

@testable import TradeFeature

private let loading = OrderScreen.Cover(text: "Membuka formulir pesanan…", tryAgain: nil)
private let failed = OrderScreen.Cover(text: "Formulir pesanan gagal dibuka.", tryAgain: "Coba lagi")
private let confirmed = "Pesanan dikonfirmasi.\nBeli: 1,5 KOI\nTotal: Rp15.675"

/// An order that the page can't tell about any more is named by the app.
extension OrderPageScreenTests {
    /// The page comes back empty and knows nothing of the order.
    @Test func anOrderIsStillNamedWhenThePageIsLoadedAgainAndWhenItEnds() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.order("1,5")
        #expect(form.screen.state.confirmedOrder == nil)
        try form.endWebProcess()
        #expect(form.screen.state.confirmedOrder == confirmed)
        try await wait(for: "the form") { form.screen.state.cover == nil }
        #expect(form.screen.state.confirmedOrder == confirmed)
        try form.endWebProcess()
        #expect(form.screen.state.cover == failed)
        #expect(form.screen.state.confirmedOrder == confirmed)
        form.screen.tryAgain()
        #expect(form.screen.state.confirmedOrder == confirmed)
    }

    /// The sheet has named the coin and the side of the order. The line must not say anything else, also when the page
    /// has asked for another coin than the one of its screen.
    @Test func theLineNamesTheOrderAndNotTheScreen() async throws {
        let form = try await TestApp().openForm("KOI")
        try await form.askForReview(of: [
            "orderId": "3f2b8c1e-5d47-4a90-9b6e-0c7d1a2e4f58", "symbol": "TEAPOT", "side": "sell", "type": "market",
            "quantity": "1.5",
        ])
        form.screen.confirm(try await form.sheet())
        try form.endWebProcess()
        #expect(
            form.screen.state.confirmedOrder == """
                Pesanan dikonfirmasi.
                Jual: 1,5 TEAPOT
                Total: Rp1.875.000
                """)
    }

    /// Otherwise the person could take the first order for the second one, which nobody has confirmed.
    @Test func theNextSheetEndsTheLineAboutTheOrderBefore() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.order("1,5")
        try form.endWebProcess()
        #expect(form.screen.state.confirmedOrder == confirmed)
        try await wait(for: "the form") { form.screen.state.cover == nil }
        try await form.type("1,5", into: "quantity")
        _ = try await form.review()
        #expect(form.screen.state.confirmedOrder == nil)
        test.clock.advance(by: .seconds(31))
        try form.endWebProcess()
        #expect(form.screen.state.sheet == nil)
        #expect(form.screen.state.confirmedOrder == nil)
        #expect(test.app.bridge.orders.count == 1)
    }

    /// The web process ends in the moment of the tap. The bridge hears of its end first, so there is no order.
    @Test func nothingIsNamedWhenTheTapCameTooLate() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        let screen = form.screen
        try await form.type("1,5", into: "quantity")
        var isOver = false
        screen.onChange = {
            guard let sheet = screen.state.sheet, !isOver else { return }
            isOver = true
            try? form.endWebProcess()
            screen.confirm(sheet)
        }
        try await form.tap("review")
        try await wait(for: "the next visit") { isOver && screen.state.cover == loading }
        #expect(test.app.bridge.orders.isEmpty)
        #expect(screen.state.confirmedOrder == nil)
        #expect(screen.state.sheet == nil)
    }
}
