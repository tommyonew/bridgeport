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
        app.navigationBars.buttons.firstMatch.press(forDuration: 1.5)
        // Beside the menu, which closes it.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)).tap()
        app.onPage("Dibatalkan. Pesanan ini tidak dibuat.").expectToExist()
        app.buttons["Periksa pesanan"].tap()
        app.staticTexts["Periksa pesanan Anda"].expectToExist()
    }

    private func startWithAnOrder(afterTouch milliseconds: Int) -> XCUIApplication {
        let app = XCUIApplication.launch(.indonesia, "-reviewAfterTouch", "\(milliseconds)")
        app.cells["Koi, KOI"].tap()
        app.type("1,5", into: "Jumlah")
        app.closeKeyboard()
        return app
    }
}
