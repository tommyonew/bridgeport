import BridgeContract
import Testing

@testable import TradeFeature

extension OrderPageScreenTests {
    @Test func anOrderGoesFromTheFormToTheConfirmationAndBackToThePrices() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.type("1,5", into: "quantity")
        let sheet = try await form.review()
        #expect(test.app.bridge.orders.isEmpty)
        form.screen.confirm(sheet)
        #expect(form.screen.state.sheet == nil)
        #expect(Array(test.app.bridge.orders.values) == [sheet.review])
        try await form.waitUntilItShows("Pesanan dikonfirmasi.")
        #expect(try await form.shows("Total: Rp15.675"))
        #expect(form.screen.state.confirmedOrder == nil, "the page has said it")
        #expect(!form.screen.state.isOver)
        try await form.tap("close")
        try await wait(for: "the way back") { form.screen.state.isOver }
        #expect(form.screen.state.page == nil)
    }

    @Test func swipingDownCancels() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.type("1,5", into: "quantity")
        let sheet = try await form.review()
        form.screen.sheetIsGone(sheet)
        #expect(form.screen.state.sheet == nil)
        try await form.waitUntilItShows("Dibatalkan. Pesanan ini tidak dibuat.")
        #expect(test.app.bridge.orders.isEmpty)
        // A confirmed order would get its answer again without a sheet.
        let next = try await form.review()
        #expect(next != sheet)
        #expect(next.review.order == sheet.review.order)
    }

    @Test func theCancelButtonLeavesNoOrder() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.type("1,5", into: "quantity")
        let sheet = try await form.review()
        form.screen.cancel(sheet)
        try await form.waitUntilItShows("Dibatalkan. Pesanan ini tidak dibuat.")
        form.screen.confirm(sheet)
        #expect(test.app.bridge.orders.isEmpty, "a tap after the end")
    }

    /// UIKit also reports that the sheet is gone when it was a tap that closed it.
    @Test func afterConfirmNothingElseOnTheSheetCounts() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.type("1,5", into: "quantity")
        let sheet = try await form.review()
        form.screen.confirm(sheet)
        form.screen.confirm(sheet)
        form.screen.cancel(sheet)
        form.screen.sheetIsGone(sheet)
        try await form.waitUntilItShows("Pesanan dikonfirmasi.")
        #expect(Array(test.app.bridge.orders.values) == [sheet.review])

        try await form.type("2", into: "quantity")
        let next = try await form.review()
        form.screen.confirm(sheet)
        form.screen.sheetIsGone(sheet)
        #expect(form.screen.state.sheet == next, "a late report about the first sheet")
        #expect(test.app.bridge.orders.count == 1)
    }

    @Test func leavingTheScreenClosesTheSheetWithoutAnOrder() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.type("1,5", into: "quantity")
        let sheet = try await form.review()
        form.screen.close()
        #expect(form.screen.state.sheet == nil)
        form.screen.confirm(sheet)
        #expect(test.app.bridge.orders.isEmpty)
    }

    @Test func theScreenIsFreedAfterClosing() async throws {
        let test = try TestApp()
        weak var screen: OrderScreen?
        do {
            let form = try await test.openForm()
            try await form.type("1,5", into: "quantity")
            _ = try await form.review()
            screen = form.screen
            form.screen.close()
        }
        try await wait(for: "the end of the screen") { screen == nil }
    }
}
