import XCTest

/// WebKit on iOS brings a style of its own for some controls. So only a phone shows whether the page looks right.
@MainActor final class ChoiceTests: XCTestCase {
    func test_eachChoiceIsOneBoxThatCanBeTappedAtItsEdge() throws {
        continueAfterFailure = false
        let app = XCUIApplication.launch(.indonesia)
        app.cells["Koi, KOI"].tap()
        app.webViews.textFields["Jumlah"].expectToExist(within: 10)
        for (one, other) in [("Beli", "Jual"), ("Market", "Limit")] {
            let boxes = [one, other].map { app.webViews.otherElements[$0].firstMatch }
            XCTAssertEqual(boxes[0].frame.width, boxes[1].frame.width, accuracy: 1)
            XCTAssertEqual(boxes[0].frame.minY, boxes[1].frame.minY, accuracy: 1)
            XCTAssertGreaterThan(boxes[1].frame.maxX, app.frame.width - 24, "the two share the whole width")
            let picture = app.screenshot().image
            for box in boxes { expectOneBox(box, in: picture, of: app) }

            XCTAssertEqual(boxes[1].value as? String, "0")
            // Eight points from the lower right corner, where no word stands.
            boxes[1].coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 1)).withOffset(CGVector(dx: -8, dy: -8)).tap()
            XCTAssertEqual(boxes[1].value as? String, "1")
        }
    }

    /// Near each side, it has the colour of a field and not the one of the page. VoiceOver’s frame is no proof: it goes
    /// around the word as well.
    private func expectOneBox(_ box: XCUIElement, in picture: UIImage, of app: XCUIApplication) {
        let frame = box.frame
        XCTAssertGreaterThanOrEqual(frame.height, 43.99, box.label)
        let field = app.webViews.textFields["Jumlah"].frame
        let inside = picture.gray(at: CGPoint(x: field.midX, y: field.minY + 8))
        let outside = picture.gray(at: CGPoint(x: field.minX - 8, y: field.midY))
        XCTAssertNotEqual(inside, outside)
        let edges = [
            CGPoint(x: frame.minX + 8, y: frame.midY), CGPoint(x: frame.maxX - 8, y: frame.midY),
            CGPoint(x: frame.minX + 24, y: frame.minY + 6), CGPoint(x: frame.maxX - 24, y: frame.maxY - 6),
        ]
        XCTAssertEqual(edges.map(picture.gray), [inside, inside, inside, inside], box.label)
    }
}

extension UIImage {
    /// How light the picture is at this place, in points, from 0 for black to 255 for white.
    func gray(at place: CGPoint) -> UInt8 {
        let corner = CGPoint(x: min(place.x * scale, size.width * scale - 1), y: place.y * scale)
        guard let pixel = cgImage?.cropping(to: CGRect(origin: corner, size: CGSize(width: 1, height: 1)))
        else { return 0 }
        var gray: UInt8 = 0
        CGContext(
            data: &gray, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 1, space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        )?.draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return gray
    }
}
