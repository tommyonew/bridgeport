import BridgeContract
import Foundation
import OrderPage
import Testing

@testable import TradeFeature

/// The app without UIKit: the real bridge and the real order page, on a clock that stands still. A test holds it until
/// its end, because the files of the page go away with it.
@MainActor
final class TestApp {
    enum Page { case real, untouched, empty }

    /// WebKit gives no animation frames to a web view that is in no visible window: `document.visibilityState` is
    /// “hidden” there. So the copy of the page brings its own, in these lines before its script.
    static let frames = "window.requestAnimationFrame = (draw) => setTimeout(draw);\n"

    /// The links that the app was asked to open outside.
    @MainActor final class Outside {
        var links: [URL] = []
    }

    let clock = TestClock()
    let outside = Outside()
    let app: TradeApp
    /// Of its own, because no two bridges may serve the same one.
    let folder: URL

    init(
        _ word: String = "indonesia", phone: [String] = ["id-ID"], pricesMove: Bool = true, page: Page = .real
    ) throws {
        folder = URL.temporaryDirectory.appending(path: "TradeFeatureTests-\(UUID().uuidString)")
        switch page {
        case .real:
            try FileManager.default.copyItem(at: OrderPage.folder, to: folder)
            let script = folder.appending(path: "page/main.js")
            try (TestApp.frames + String(contentsOf: script, encoding: .utf8))
                .write(to: script, atomically: true, encoding: .utf8)
        case .untouched: try FileManager.default.copyItem(at: OrderPage.folder, to: folder)
        case .empty: try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        app = TradeApp(
            word: word, phone: phone, seed: 7, pricesMove: pricesMove, page: folder, clock: clock,
            openOutside: { [outside] in outside.links.append($0) })
    }

    deinit { try? FileManager.default.removeItem(at: folder) }

    /// Moves the clock by a second and waits until the prices have moved once.
    func movePrices() async throws {
        let old = app.list
        clock.advance(by: .seconds(1))
        try await wait(for: "new prices") { app.list != old }
    }
}

/// Looks again every few milliseconds, for at most 5 seconds.
@MainActor
func wait(
    for what: String, at place: SourceLocation = #_sourceLocation, _ isThere: () async throws -> Bool
) async throws {
    let end = ContinuousClock.now + .seconds(5)
    while try await !isThere() {
        try #require(ContinuousClock.now < end, "“\(what)” didn't come in 5 seconds", sourceLocation: place)
        try await Task.sleep(for: .milliseconds(2))
    }
}

func symbol(_ text: String) throws -> Symbol { try #require(Symbol(rawValue: text)) }
