import XCTest

/// Every screen of both versions, in light and in dark, and once more with the largest text. The result bundle keeps a
/// picture of each one.
@MainActor final class AuditTests: XCTestCase {
    /// What a person fills in and taps on the way, in the language of the version.
    private struct Way {
        let version: Version
        let entries: [(field: String, text: String)]
        let review: String, cancel: String, failed: String, tryAgain: String
    }

    private let ways = [
        Way(
            version: .indonesia, entries: [("Jumlah", "1,5")], review: "Periksa pesanan", cancel: "Batal",
            failed: "Formulir pesanan gagal dibuka.", tryAgain: "Coba lagi"),
        Way(
            version: .turkey, entries: [("Miktar", "10"), ("Limit fiyatı", "26,5")], review: "Emri kontrol et",
            cancel: "Vazgeç", failed: "Emir formu açılamadı.", tryAgain: "Tekrar dene"),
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
        for (field, text) in way.entries { app.type(text, into: field) }
        app.closeKeyboard()
        try audit(app, "\(way.version)-3-form-filled-in", downTo: review)
        review.tap()
        app.buttons[way.cancel].expectToExist()
        try audit(app, "\(way.version)-4-sheet", downTo: app.buttons[way.cancel])

        app = launch(way.version, "-pageIsMissing", "YES")
        app.cells["Koi, KOI"].tap()
        app.staticTexts[way.failed].expectToExist(within: 10)
        try audit(app, "\(way.version)-5-failed", downTo: app.buttons[way.tryAgain])
    }

    private func launch(_ version: Version, _ arguments: String...) -> XCUIApplication {
        let size = hasLargestText ? "UICTContentSizeCategoryAccessibilityXXXL" : "UICTContentSizeCategoryL"
        XCUIDevice.shared.appearance = .light
        return .launch(version, "-UIPreferredContentSizeCategoryName", size, arguments.first ?? "-none", "YES")
    }

    /// Goes on until the last element is on the screen as a whole, because the audit sees only what a person sees.
    private func audit(_ app: XCUIApplication, _ screen: String, downTo last: XCUIElement) throws {
        for part in 1...6 {
            if part > 1 { app.swipeUp(velocity: .slow) }
            let isLastPart = last.isHittable && app.frame.contains(last.frame)
            let name = part == 1 ? screen : "\(screen)-\(part)"
            if hasLargestText {
                try auditWhatIsSeen(app, "\(name)-largest")
            } else {
                for look in [XCUIDevice.Appearance.light, .dark] {
                    XCUIDevice.shared.appearance = look
                    expectLook(look, of: app)
                    try auditWhatIsSeen(app, "\(name)-\(look == .dark ? "dark" : "light")")
                }
                XCUIDevice.shared.appearance = .light
                expectLook(.light, of: app)
            }
            if isLastPart { return }
        }
        XCTFail("\(last) can’t be reached on \(screen)")
    }

    private func auditWhatIsSeen(_ app: XCUIApplication, _ name: String) throws {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
        try app.performAccessibilityAudit { issue in
            self.issues.append("\(name): \(issue.compactDescription), \(issue.element?.description ?? "no name")")
            return true
        }
    }

    /// The app follows a moment after the switch, and an audit before that would look at the wrong colours. So this
    /// waits for the background in the corner of the screen.
    private func expectLook(_ look: XCUIDevice.Appearance, of app: XCUIApplication) {
        for _ in 1...20 {
            let gray = app.screenshot().image.gray(at: .zero)
            if look == .dark ? gray < 40 : gray > 150 { return }
            RunLoop.current.run(until: .now + 0.25)
        }
        XCTFail("the screen didn’t change its look")
    }
}
