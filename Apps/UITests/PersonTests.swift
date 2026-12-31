import XCTest

/// What a person notices at once, and what no other test sees.
@MainActor final class PersonTests: XCTestCase {
    override func setUp() async throws { continueAfterFailure = false }

    func test_theListFollowsThePricesAndTwoQuickTapsOpenOneForm() throws {
        let app = XCUIApplication.launch(.indonesia, "-pricesStandStill", "NO", "-chooseRowTwice", "YES")
        let koi = app.cells["Koi, KOI"]
        let first = try XCTUnwrap(koi.value as? String)
        koi.expect("value != '\(first)'")

        koi.tap()
        app.navigationBars["Pesanan baru"].expectToExist()
        app.onPage("Jenis pesanan").expectToExist()
        app.navigationBars.buttons.firstMatch.tap()
        app.navigationBars["Daftar harga"].expectToExist()
        app.navigationBars["Pesanan baru"].expectToGo()
    }

    /// With the largest text, where a long number has the least room. The first sheet is left with the gesture of
    /// VoiceOver, and the page ends in the background after the order, as it can when iOS needs its memory.
    func test_aLargeOrderIsReadInFullAlsoWhenItsPageHasEnded() throws {
        let largest = "UICTContentSizeCategoryAccessibilityXXXL"
        let app = XCUIApplication.launch(
            .indonesia, "-escapeFromSheet", "YES", "-pageEndsInBackground", "YES",
            "-UIPreferredContentSizeCategoryName", largest)
        app.cells["Koi, KOI"].tap()
        app.type("123456,8", into: "Jumlah")
        app.closeKeyboard()
        let review = app.buttons["Periksa pesanan"], confirm = app.buttons["Konfirmasi"]
        review.tap()
        app.staticTexts["Periksa pesanan Anda"].expectToExist()
        app.staticTexts["Periksa pesanan Anda"].expectToGo()
        app.onPage("Dibatalkan. Pesanan ini tidak dibuat.").expectToExist()

        app.swipeUp()
        review.tap()
        confirm.expectToExist()
        for _ in 1...3 where !confirm.isHittable { app.swipeUp(velocity: .slow) }
        try app.expectToSee("Rp1.290.123.560")
        confirm.tap()
        app.onPage("Pesanan dikonfirmasi.").expectToExist()

        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5))
        app.activate()
        app.onPage("Pesanan dikonfirmasi.").expectToGo()
        try app.expectToSee("Beli: 123.456,8 KOI")
        try app.expectToSee("Total: Rp1.290.123.560")
        keepPicture(of: app, "indonesia-7-page-has-ended-largest")
    }
}
