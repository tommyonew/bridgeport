import XCTest

/// With the largest text, the keyboard lies over “Review order”.
@MainActor final class KeyboardTests: XCTestCase {
    func test_reviewOrderCanBeReachedWhileTheKeyboardIsOpen() {
        continueAfterFailure = false
        let largest = "UICTContentSizeCategoryAccessibilityXXXL"
        let app = XCUIApplication.launch(.indonesia, "-UIPreferredContentSizeCategoryName", largest)
        app.cells["Koi, KOI"].tap()
        app.type("1,5", into: "Jumlah")
        let review = app.buttons["Periksa pesanan"]
        let keyboard = app.keyboards.firstMatch
        XCTAssertGreaterThan(review.frame.maxY, keyboard.frame.minY, "nothing lies over the button, so this shows nothing")

        // From just above the keyboard to just below the title. A swipe over the whole screen would start on the keys.
        let top = app.coordinate(withNormalizedOffset: .zero)
        let start = top.withOffset(CGVector(dx: app.frame.midX, dy: keyboard.frame.minY - 120))
        start.press(forDuration: 0.1, thenDragTo: top.withOffset(CGVector(dx: app.frame.midX, dy: 130)))
        // The bar with the check mark stands above the keys, and is 50 points high.
        XCTAssertLessThan(review.frame.maxY, keyboard.frame.minY - 50)
        review.tap()
        app.staticTexts["Periksa pesanan Anda"].expectToExist()
    }
}
