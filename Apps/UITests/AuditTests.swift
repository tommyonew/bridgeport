import XCTest

/// Every screen of both versions, in light and in dark, and once more with the largest text. The result bundle keeps a
/// picture of each one.
@MainActor final class AuditTests: XCTestCase {
    /// What a person fills in and taps on the way, in the language of the version.
    private struct Way {
        let version: Version
        let entries: [(field: String, text: String)]
        let review: String, cancel: String, failed: String, tryAgain: String, loading: String
    }

    private let ways = [
        Way(
            version: .indonesia, entries: [("Jumlah", "1,5")], review: "Periksa pesanan", cancel: "Batal",
            failed: "Formulir pesanan gagal dibuka.", tryAgain: "Coba lagi",
            loading: "Membuka formulir pesanan…"),
        Way(
            version: .turkey, entries: [("Miktar", "10"), ("Limit fiyatı", "26,5")], review: "Emri kontrol et",
            cancel: "Vazgeç", failed: "Emir formu açılamadı.", tryAgain: "Tekrar dene",
            loading: "Emir formu açılıyor…"),
    ]
    private var issues: [String] = []
    private var hasLargestText = false
    private var lookBefore = XCUIDevice.Appearance.unspecified

    override func setUp() async throws {
        continueAfterFailure = false
        lookBefore = XCUIDevice.shared.appearance
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = lookBefore
        continueAfterFailure = true
        XCTAssertTrue(issues.isEmpty, issues.joined(separator: "\n"))
    }

    func test_everyScreenPassesTheAccessibilityAudit() throws {
        for way in ways { try auditEveryScreen(on: way) }
    }

    func test_everyScreenPassesTheAccessibilityAuditWithTheLargestText() throws {
        hasLargestText = true
        for way in ways { try auditEveryScreen(on: way) }
    }

    private func auditEveryScreen(on way: Way) throws {
        var app = launch(way.version)
        try audit(app, "\(way.version)-1-list", downTo: app.cells["Spoon, SPOON"])
        app.cells["Koi, KOI"].tap()
        let review = app.buttons[way.review]
        review.expectToExist(within: 10)
        try audit(app, "\(way.version)-2-form", downTo: review)
        // With the largest text, the keyboard lies over the next field.
        for (field, text) in way.entries {
            app.type(text, into: field)
            app.closeKeyboard()
        }
        try audit(app, "\(way.version)-3-form-filled-in", downTo: review)
        review.tap()
        app.buttons[way.cancel].expectToExist()
        try audit(app, "\(way.version)-4-sheet", downTo: app.buttons[way.cancel])

        app = launch(way.version, "-pageIsMissing", "YES")
        app.cells["Koi, KOI"].tap()
        app.staticTexts[way.failed].expectToExist(within: 10)
        try audit(app, "\(way.version)-5-failed", downTo: app.buttons[way.tryAgain])
        app.buttons[way.tryAgain].tap()
        app.staticTexts[way.loading].expectToExist()
    }

    private func launch(_ version: Version, _ arguments: String...) -> XCUIApplication {
        let size = hasLargestText ? "UICTContentSizeCategoryAccessibilityXXXL" : "UICTContentSizeCategoryL"
        XCUIDevice.shared.appearance = .light
        return .launch(version, "-UIPreferredContentSizeCategoryName", size, arguments.first ?? "-none", "YES")
    }

    /// Scrolls until the last element is on the screen as a whole, because an audit sees only what a person sees. The
    /// audits come on the way back: they change the text size for a moment, and after that nothing can be measured.
    private func audit(_ app: XCUIApplication, _ screen: String, downTo last: XCUIElement) throws {
        let looks = hasLargestText ? [XCUIDevice.Appearance.light] : [.light, .dark]
        var parts = 1
        for look in looks { keepPicture(of: app, screen, in: look) }
        while !last.isHittable || !app.frame.contains(last.frame) {
            guard parts < 6 else { return XCTFail("\(last) can’t be reached on \(screen)") }
            app.swipeUp(velocity: .slow)
            parts += 1
            for look in looks { keepPicture(of: app, "\(screen)-\(parts)", in: look) }
        }
        for part in (1...parts).reversed() {
            for look in looks {
                show(look, in: app)
                try auditWhatIsSeen(app, "\(screen)-\(part) \(look == .dark ? "dark" : "light")")
            }
            if part > 1 { app.swipeDown(velocity: .slow) }
        }
        show(.light, in: app)
    }

    private func auditWhatIsSeen(_ app: XCUIApplication, _ name: String) throws {
        let isOverThePage = name.contains("sheet") && !hasLargestText
        try app.performAccessibilityAudit { issue in
            // The dimmed page behind the sheet, for example its word “Market”. VoiceOver must not get there, and the
            // audit can’t name it. The largest text has no such exception, because there the sheet covers the page.
            let isBehind = isOverThePage && issue.auditType == .elementDetection && issue.element == nil
            let element = issue.element?.description ?? "no name"
            if !isBehind { self.issues.append("\(name): \(issue.compactDescription), \(element)") }
            return true
        }
    }

    private func keepPicture(of app: XCUIApplication, _ name: String, in look: XCUIDevice.Appearance) {
        show(look, in: app)
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = "\(name)-\(hasLargestText ? "largest" : look == .dark ? "dark" : "light")"
        picture.lifetime = .keepAlways
        add(picture)
    }

    /// The app follows a moment after the switch, and an audit before that would look at the wrong colours. So this
    /// waits for the background in the corner of the screen.
    private func show(_ look: XCUIDevice.Appearance, in app: XCUIApplication) {
        XCUIDevice.shared.appearance = look
        for _ in 1...20 {
            let gray = app.screenshot().image.gray(at: .zero)
            if look == .dark ? gray < 40 : gray > 150 { return }
            RunLoop.current.run(until: .now + 0.25)
        }
        XCTFail("the screen didn’t change its look")
    }
}
