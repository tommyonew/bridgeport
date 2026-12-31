import XCTest

/// With this start argument, a person at a real iPhone gets the times without a cable and without a log.
@MainActor final class TimingTests: XCTestCase {
    func test_theTimesOfTheOpeningsStandOnTheScreenInTheEnd() {
        continueAfterFailure = false
        let app = XCUIApplication.launch(.indonesia, "-timeOpenings", "4")
        let alert = app.alerts["Opening times"]
        alert.expectToExist(within: 60)
        for kind in ["with a prepared web view", "without one"] {
            let text = "2 times \(kind), in milliseconds:"
            alert.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.expectToExist()
        }
        alert.buttons["OK"].tap()
        app.navigationBars["Pesanan baru"].expectToExist()
    }
}
