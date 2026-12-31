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
        #expect(form.screen.state.outcome == nil)
        try form.endWebProcess()
        #expect(form.screen.state.outcome == confirmed)
        try await wait(for: "the form") { form.screen.state.cover == nil }
        #expect(form.screen.state.outcome == confirmed)
        try form.endWebProcess()
        #expect(form.screen.state.cover == failed)
        #expect(form.screen.state.outcome == confirmed)
        form.screen.tryAgain()
        #expect(form.screen.state.outcome == confirmed)
    }

    /// The sheet has named the coin and the side of the order. The line must not say anything else, also when the page
    /// has asked for another coin than the one of its screen.
    @Test func theLineNamesTheOrderAndNotTheScreen() async throws {
        let test = try TestApp()
        let form = try await test.openForm("KOI")
        try await form.askForReview(of: [
            "orderId": "3f2b8c1e-5d47-4a90-9b6e-0c7d1a2e4f58", "symbol": "TEAPOT", "side": "sell", "type": "market",
            "quantity": "1.5",
        ])
        form.screen.confirm(try await form.sheet())
        try form.endWebProcess()
        #expect(
            form.screen.state.outcome == """
                Pesanan dikonfirmasi.
                Jual: 1,5 TEAPOT
                Total: Rp1.875.000
                """)
        #expect(test.app.bridge.orders.count == 1)
    }

    /// Otherwise the person could take the first order for the second one, which nobody has confirmed.
    @Test func theNextSheetEndsTheLineAboutTheOrderBefore() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.order("1,5")
        try form.endWebProcess()
        #expect(form.screen.state.outcome == confirmed)
        try await wait(for: "the form") { form.screen.state.cover == nil }
        try await form.type("1,5", into: "quantity")
        _ = try await form.review()
        #expect(form.screen.state.outcome == nil)
        test.clock.advance(by: .seconds(31))
        try form.endWebProcess()
        #expect(form.screen.state.sheet == nil)
        #expect(form.screen.state.outcome == nil)
        #expect(test.app.bridge.orders.count == 1)
    }

    /// The web process ends in the moment of the tap. The bridge hears of its end first, so there is no order.
    @Test func aTapOnConfirmThatCameTooLateSaysThatThereIsNoOrder() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.type("1,5", into: "quantity")
        try await form.whenTheSheetOpens { sheet in
            try? form.endWebProcess()
            form.screen.confirm(sheet)
        }
        try await wait(for: "the next visit") { form.screen.state.cover == loading }
        #expect(test.app.bridge.orders.isEmpty)
        #expect(form.screen.state.outcome == "Pesanan ini tidak dibuat.")
        #expect(form.screen.state.sheet == nil)
        try form.endWebProcess()
        #expect(form.screen.state.cover == failed)
        #expect(form.screen.state.outcome == "Pesanan ini tidak dibuat.")
        form.screen.tryAgain()
        try await wait(for: "the form") { form.screen.state.cover == nil }
        try await form.type("1,5", into: "quantity")
        _ = try await form.review()
        #expect(form.screen.state.outcome == nil, "it could be taken for the order on this sheet")
    }

    /// The sheet is already on its way out, but the finger was on the button before.
    @Test func aTapOnASheetThatTheAppHasTakenAwaySaysThatThereIsNoOrder() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.type("1,5", into: "quantity")
        let sheet = try await form.review()
        try form.endWebProcess()
        #expect(form.screen.state.sheet == nil)
        #expect(form.screen.state.outcome == nil, "nobody has tapped yet")
        form.screen.confirm(sheet)
        #expect(form.screen.state.outcome == "Pesanan ini tidak dibuat.")
        #expect(test.app.bridge.orders.isEmpty)
        try form.endWebProcess()
        #expect(form.screen.state.cover == failed)
        #expect(form.screen.state.outcome == "Pesanan ini tidak dibuat.", "the end of the page changes nothing")
    }

    /// The first sheet is on its way out while the next one opens. A person could take the line for the next order.
    @Test func aLateTapOnASheetSaysNothingWhenTheNextOneIsThere() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.type("1,5", into: "quantity")
        let first = try await form.review()
        try form.endWebProcess()
        try await wait(for: "the form") { form.screen.state.cover == nil }
        try await form.type("1,5", into: "quantity")
        let next = try await form.review()
        form.screen.confirm(first)
        #expect(form.screen.state.outcome == nil)
        #expect(form.screen.state.sheet == next)
        #expect(test.app.bridge.orders.isEmpty)
    }

    /// The person knows that there is no order.
    @Test func nothingIsSaidAfterCancelWhenThePageHasJustGone() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.type("1,5", into: "quantity")
        try await form.whenTheSheetOpens { sheet in
            try? form.endWebProcess()
            form.screen.cancel(sheet)
            form.screen.confirm(sheet)
        }
        try await wait(for: "the next visit") { form.screen.state.cover == loading }
        #expect(form.screen.state.outcome == nil)
        try await wait(for: "the form") { form.screen.state.cover == nil }
        try await form.type("1,5", into: "quantity")
        let sheet = try await form.review()
        try form.endWebProcess()
        form.screen.sheetIsGone(sheet)
        form.screen.confirm(sheet)
        #expect(form.screen.state.outcome == nil, "it was swiped down, or has left the screen")
        #expect(test.app.bridge.orders.isEmpty)
    }

    /// The sheet that is gone could be confirmed no more, but the one before was.
    @Test func aLateTapOnAConfirmedSheetSaysNothingWrong() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.type("1,5", into: "quantity")
        let sheet = try await form.review()
        form.screen.confirm(sheet)
        try form.endWebProcess()
        form.screen.confirm(sheet)
        #expect(form.screen.state.outcome == confirmed)
        #expect(test.app.bridge.orders.count == 1)
    }
}

extension OpenForm {
    /// Taps “Review order” and does this in the moment when the screen gets the sheet, as a callback does it.
    fileprivate func whenTheSheetOpens(_ react: @escaping (OrderSheet) -> Void) async throws {
        var hasReacted = false
        screen.onChange = {
            guard let sheet = screen.state.sheet, !hasReacted else { return }
            hasReacted = true
            react(sheet)
        }
        try await tap("review")
        try await wait(for: "the sheet") { hasReacted }
        screen.onChange = {}
    }
}
