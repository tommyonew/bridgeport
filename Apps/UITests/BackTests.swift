import XCTest

/// The order arrives while a finger lies on “Back”. Then UIKit puts the menu of “Back” over the sheet, or doesn’t open
/// the sheet at all.
@MainActor final class BackTests: XCTestCase {
    override func setUp() async throws { continueAfterFailure = false }

    func test_noSheetStaysOverTheList() {
        let app = startWithAnOrder(afterTouch: 300)
        app.navigationBars.buttons.firstMatch.press(forDuration: 0.5)
        app.navigationBars["Daftar harga"].expectToExist()
        app.staticTexts["Periksa pesanan Anda"].expectToGo()
        app.cells["Koi, KOI"].tap()
        app.type("1,5", into: "Jumlah")
        app.closeKeyboard()
        app.buttons["Periksa pesanan"].tap()
        app.staticTexts["Periksa pesanan Anda"].expectToExist()
    }

    func test_anOrderBehindTheMenuOfBackIsCancelled() {
        let app = startWithAnOrder(afterTouch: 1_000)
        // The finger slides away before it goes up, or it would choose the list in the menu.
        let away = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95))
        let back = app.navigationBars.buttons.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        back.press(forDuration: 1.5, thenDragTo: away)
        if app.buttons["Daftar harga"].exists { away.tap() }
        app.navigationBars["Pesanan baru"].expectToExist()
        app.onPage("Dibatalkan. Pesanan ini tidak dibuat.").expectToExist()
        app.buttons["Periksa pesanan"].tap()
        app.staticTexts["Periksa pesanan Anda"].expectToExist()
    }

    /// A short swipe is given up, and a long one goes back. In both, the order arrives on the way. What is seen in the
    /// end is one whole screen, and not the form below the title of the list, without “Back”.
    func test_aSwipeBackLeavesOneWholeScreen() {
        for (milliseconds, width) in [(50, 0.12), (200, 0.3)] {
            let app = startWithAnOrder(afterTouch: milliseconds)
            let height = app.navigationBars.firstMatch.frame.midY / app.frame.height
            let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.002, dy: height))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: width, dy: height))
            edge.press(forDuration: 0.02, thenDragTo: end, withVelocity: 120, thenHoldForDuration: 0.3)
            RunLoop.current.run(until: .now + 2)
            let isForm = app.webViews.firstMatch.exists, title = isForm ? "Pesanan baru" : "Daftar harga"
            XCTAssertTrue(app.navigationBars[title].exists, "\(milliseconds) ms: not below “\(title)”")
        }
    }

    /// The swipe is switched off while a sheet is there, and nobody would find out why it stays so.
    func test_theSwipeBackWorksAgainAfterASheet() {
        let app = XCUIApplication.launch(.indonesia)
        app.cells["Koi, KOI"].tap()
        app.type("1,5", into: "Jumlah")
        app.closeKeyboard()
        app.buttons["Periksa pesanan"].tap()
        app.buttons["Batal"].expectToExist()
        app.buttons["Batal"].tap()
        app.staticTexts["Periksa pesanan Anda"].expectToGo()
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.002, dy: 0.5))
        edge.press(forDuration: 0.02, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
        app.navigationBars["Daftar harga"].expectToExist()
        app.webViews.firstMatch.expectToGo()
    }

    private func startWithAnOrder(afterTouch milliseconds: Int) -> XCUIApplication {
        let app = XCUIApplication.launch(.indonesia, "-reviewAfterTouch", "\(milliseconds)")
        app.cells["Koi, KOI"].tap()
        app.type("1,5", into: "Jumlah")
        app.closeKeyboard()
        return app
    }
}
