import Testing

@testable import TradeFeature

/// What UIKit is told to do with a sheet, and what its reports lead to.
extension OrderPageScreenTests {
    /// For example while the menu of “Back” is open. UIKit says nothing then, and the page would wait for ever.
    @Test func aSheetThatDoesNotOpenIsCancelledAndTheNextOneOpens() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        var steps: [SheetTurns<OrderSheet>.Step] = []
        form.screen.onStep = { [weak screen = form.screen] step in
            steps.append(step)
            if steps.count == 1, case .open(let sheet) = step { screen?.sheetIsGone(sheet) }
        }
        try await form.type("1,5", into: "quantity")
        try await form.tap("review")
        try await wait(for: "the first sheet") { steps.count == 1 }
        #expect(form.screen.state.sheet == nil)
        try await form.waitUntilItShows("Dibatalkan. Pesanan ini tidak dibuat.")
        #expect(test.app.bridge.orders.isEmpty)
        let next = try await form.review()
        #expect(steps.last == .open(next) && steps.count == 2)
    }

    /// The way back takes half a second. A sheet that waits for its end would lie over the list.
    @Test func onTheWayBackTheSheetClosesAtOnceAndLeavesNoOrder() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        var steps: [SheetTurns<OrderSheet>.Step] = []
        form.screen.onStep = { steps.append($0) }
        try await form.type("1,5", into: "quantity")
        let sheet = try await form.review()
        form.screen.sheetIsOpen(sheet)
        #expect(steps == [.open(sheet)])
        form.screen.isLeaving()
        #expect(steps == [.open(sheet), .close(sheet)])
        form.screen.confirm(sheet)
        #expect(form.screen.state.sheet == nil && test.app.bridge.orders.isEmpty)
        // The person has changed their mind in the middle of the way.
        form.screen.sheetIsGone(sheet)
        try await form.waitUntilItShows("Dibatalkan. Pesanan ini tidak dibuat.")
        let next = try await form.review()
        #expect(steps.last == .open(next))
    }

    @Test func aSheetThatIsStillOpeningClosesAsSoonAsItIsOpenWhenItsScreenIsGone() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        var steps: [SheetTurns<OrderSheet>.Step] = []
        form.screen.onStep = { steps.append($0) }
        try await form.type("1,5", into: "quantity")
        let sheet = try await form.review()
        form.screen.isLeaving()
        form.screen.close()
        #expect(steps == [.open(sheet)], "UIKit can't close it yet")
        form.screen.sheetIsOpen(sheet)
        #expect(steps == [.open(sheet), .close(sheet)])
        form.screen.confirm(sheet)
        #expect(test.app.bridge.orders.isEmpty)
    }

    /// UIKit has nothing to close there, so its report would never come.
    @Test func aSheetThatWasSwipedDownIsNotClosedOnceMore() async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        var steps: [SheetTurns<OrderSheet>.Step] = []
        form.screen.onStep = { steps.append($0) }
        try await form.type("1,5", into: "quantity")
        let sheet = try await form.review()
        form.screen.sheetIsOpen(sheet)
        form.screen.sheetIsGone(sheet)
        #expect(steps == [.open(sheet)])
    }
}
