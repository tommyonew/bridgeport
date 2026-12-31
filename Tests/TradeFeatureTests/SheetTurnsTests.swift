import Testing

@testable import TradeFeature

/// The sheets are numbers here, because only their order counts.
struct SheetTurnsTests {
    private var turns = SheetTurns<Int>()

    @Test mutating func aSheetOpensAndCloses() {
        #expect(turns.want(1) == .open(1))
        #expect(turns.isOpen(1) == nil)
        #expect(turns.want(1) == nil, "it is there already")
        #expect(turns.want(nil) == .close(1))
        #expect(turns.isGone(1) == nil)
    }

    @Test mutating func aSheetThatIsStillOpeningIsClosedAfterwards() {
        #expect(turns.want(1) == .open(1))
        #expect(turns.want(nil) == nil)
        #expect(turns.isOpen(1) == .close(1))
        #expect(turns.isGone(1) == nil)
    }

    @Test mutating func aSheetWaitsUntilTheOneBeforeIsGone() {
        #expect(turns.want(1) == .open(1))
        #expect(turns.isOpen(1) == nil)
        #expect(turns.want(nil) == .close(1))
        #expect(turns.want(2) == nil)
        #expect(turns.isGone(1) == .open(2))
        #expect(turns.isOpen(2) == nil)
    }

    @Test mutating func onlyTheLastWishCounts() {
        #expect(turns.want(1) == .open(1))
        for wish in [nil, 2, nil, 3] { #expect(turns.want(wish) == nil) }
        #expect(turns.isOpen(1) == .close(1))
        #expect(turns.want(nil) == nil)
        #expect(turns.want(4) == nil)
        #expect(turns.isGone(1) == .open(4))
    }

    @Test mutating func aSheetThatWasSwipedDownDoesNotComeBack() {
        #expect(turns.want(1) == .open(1))
        #expect(turns.isOpen(1) == nil)
        #expect(turns.isGone(1) == nil)
        #expect(turns.want(nil) == nil, "nothing is left to close")
        #expect(turns.want(2) == .open(2))
    }

    /// The person swipes it down, and in the same moment the app closes it.
    @Test mutating func theSecondReportAboutASheetDoesNotCountForTheNextOne() {
        #expect(turns.want(1) == .open(1))
        #expect(turns.isOpen(1) == nil)
        #expect(turns.want(2) == .close(1))
        #expect(turns.isGone(1) == .open(2))
        #expect(turns.isGone(1) == nil)
        #expect(turns.isOpen(1) == nil)
        #expect(turns.want(nil) == nil, "the second one is still opening")
        #expect(turns.isOpen(2) == .close(2))
    }
}
