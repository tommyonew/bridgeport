import Vision
import XCTest

/// The two apps, each on a phone in the language of its version.
enum Version: String, CaseIterable {
    case indonesia = "id", turkey = "tr"
}

extension XCUIApplication {
    /// Starts an app whose prices stand still.
    @MainActor static func launch(_ version: Version, _ arguments: String...) -> XCUIApplication {
        // Both apps and these tests have the same prefix, which is different on each Mac.
        let own = Bundle.main.bundleIdentifier ?? ""
        let app = XCUIApplication(bundleIdentifier: own.replacing("uitests.xctrunner", with: version.rawValue))
        app.launchArguments = ["-AppleLanguages", "(\(version.rawValue))", "-pricesStandStill", "YES"] + arguments
        app.launch()
        app.cells["Koi, KOI"].expectToExist(within: 20)
        return app
    }

    /// Types into an empty field of the page. The keys need a moment to get there, and a tap on the next button could
    /// overtake the last ones.
    @MainActor func type(_ text: String, into label: String, line: UInt = #line) {
        let field = webViews.textFields[label]
        field.expectToExist(line: line)
        field.tap()
        field.expect("hasKeyboardFocus == true", line: line)
        field.typeText(text)
        field.expect("value == '\(text)'", line: line)
    }

    /// Above the keyboard stand the buttons for the field before, the next one, and the end.
    @MainActor func closeKeyboard(line: UInt = #line) {
        toolbars.buttons.element(boundBy: 2).tap()
        keyboards.firstMatch.expectToGo(line: line)
    }

    /// Each line of the native sheet is one thing. The page below has the same words, but not with these values.
    @MainActor func expectSheet(_ lines: [(label: String, value: String)], line: UInt = #line) {
        for (label, value) in lines {
            let both = NSPredicate(format: "label == %@ AND value == %@", label, value)
            staticTexts.matching(both).firstMatch.expectToExist(line: line)
        }
    }

    /// A text on the page, or a part of one.
    @MainActor func onPage(_ text: String) -> XCUIElement {
        webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}

extension XCUIElement {
    /// Asks first, because waiting takes a second also when the element is already there.
    func expectToExist(within seconds: TimeInterval = 5, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(exists || waitForExistence(timeout: seconds), "\(self) is missing", file: file, line: line)
    }

    func expect(_ state: String, file: StaticString = #filePath, line: UInt = #line) {
        let isThere = XCTNSPredicateExpectation(predicate: NSPredicate(format: state), object: self)
        let end = XCTWaiter.wait(for: [isThere], timeout: 10)
        XCTAssertEqual(end, .completed, "\(self) isn’t “\(state)”", file: file, line: line)
    }

    func expectToGo(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(!exists || waitForNonExistence(timeout: 5), "\(self) is still there", file: file, line: line)
    }
}

extension XCUIApplication {
    /// Reads the picture of the screen, as a person does. The words of VoiceOver can be right although a text is
    /// missing, cut off or broken into two lines.
    @MainActor func textsSeen() throws -> [String] {
        let request = VNRecognizeTextRequest()
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: XCTUnwrap(screenshot().image.cgImage)).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
    }

    @MainActor func expectToSee(_ text: String, line: UInt = #line) throws {
        var seen: [String] = []
        for _ in 1...10 {
            seen = try textsSeen()
            if seen.contains(text) { return }
            RunLoop.current.run(until: .now + 0.5)
        }
        XCTFail("“\(text)” can’t be seen, but \(seen)", line: line)
    }
}

extension XCTestCase {
    @MainActor func keepPicture(of app: XCUIApplication, _ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
