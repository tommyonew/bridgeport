import XCTest

/// A sheet that isn’t as high as the screen is made of glass by itself. In the dark, the blue button of the page then
/// shines through behind one of the lines, as if this line were marked.
@MainActor final class SheetTests: XCTestCase {
    override func tearDown() async throws { XCUIDevice.shared.appearance = .light }

    func test_nothingShinesThroughTheSheet() {
        continueAfterFailure = false
        for look in [XCUIDevice.Appearance.light, .dark] {
            XCUIDevice.shared.appearance = look
            let app = XCUIApplication.launch(.indonesia)
            app.cells["Koi, KOI"].tap()
            app.type("1,5", into: "Jumlah")
            app.closeKeyboard()
            app.buttons["Periksa pesanan"].tap()
            let title = app.staticTexts["Periksa pesanan Anda"], cancel = app.buttons["Batal"]
            cancel.expectToExist()
            RunLoop.current.run(until: .now + 1)

            // Between the edge of the sheet and its content, from the title down to the last button.
            let picture = app.screenshot().image
            let heights = stride(from: title.frame.minY, to: cancel.frame.maxY, by: 4)
            let grays = Set(heights.map { picture.gray(at: CGPoint(x: cancel.frame.minX - 6, y: $0)) })
            XCTAssertEqual(grays.count, 1, "\(look == .dark ? "dark" : "light"): \(grays.sorted())")
        }
    }

    /// On an iPhone, a swipe from the edge can take the sheet away without a report. The page must not wait for good.
    func test_aSheetThatTheSystemTakesAwayCancelsItsOrder() {
        continueAfterFailure = false
        let app = XCUIApplication.launch(.indonesia, "-sheetVanishes", "YES")
        app.cells["Koi, KOI"].tap()
        app.type("1,5", into: "Jumlah")
        app.closeKeyboard()
        let review = app.buttons["Periksa pesanan"], title = app.staticTexts["Periksa pesanan Anda"]
        review.tap()
        app.onPage("Dibatalkan. Pesanan ini tidak dibuat.").expectToExist(within: 8)
        title.expectToGo()
        review.tap()
        title.expectToExist()
    }
}
