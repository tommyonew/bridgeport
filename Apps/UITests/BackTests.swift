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

    private func startWithAnOrder(afterTouch milliseconds: Int) -> XCUIApplication {
        let app = XCUIApplication.launch(.indonesia, "-reviewAfterTouch", "\(milliseconds)")
        app.cells["Koi, KOI"].tap()
        app.type("1,5", into: "Jumlah")
        app.closeKeyboard()
        return app
    }
}
