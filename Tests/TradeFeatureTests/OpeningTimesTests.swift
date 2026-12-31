import Testing
import TradeFeature

/// Every other opening finds a prepared web view, so both kinds meet a phone that is equally warm.
@Test func everyOtherOpeningIsPrepared() {
    var times = OpeningTimes()
    var kinds: [Bool] = []
    for _ in 1...4 {
        kinds.append(times.nextIsPrepared)
        times.add(.milliseconds(1))
    }
    #expect(kinds == [false, true, false, true])
}

/// They stand in the order in which they were measured, so a phone that gets slower can be seen.
@Test func theTimesAreWrittenDownWithTheirMedianAndTheSlowest() {
    var times = OpeningTimes()
    for time in [310.4, 95, 290, 105, 899.6, 80] { times.add(.milliseconds(time)) }
    #expect(
        times.summary == """
            3 times with a prepared web view, in milliseconds:
            median 95, slowest 105
            95 105 80
            3 times without one, in milliseconds:
            median 310, slowest 900
            310 290 900
            """)
}

/// Between the two in the middle, because neither of them has as many times below as above.
@Test func theMedianOfAnEvenNumberLiesBetweenTheTwoInTheMiddle() {
    var times = OpeningTimes()
    for time in [500, 100, 200, 140, 400, 110, 300, 130] { times.add(.milliseconds(time)) }
    #expect(times.summary.contains("\nmedian 120, slowest 140\n"))
    #expect(times.summary.contains("\nmedian 350, slowest 500\n"))
}

@Test func aKindThatWasNeverMeasuredHasNoTimes() {
    var times = OpeningTimes()
    #expect(times.summary == "0 times with a prepared web view\n0 times without one")
    times.add(.milliseconds(300))
    #expect(times.summary.hasPrefix("0 times with a prepared web view\n1 times without one, in milliseconds:\n"))
}
