import BridgeContract
import Testing
import WebKit

/// All tests of the page trust these helpers.
@MainActor @Suite(.serialized, .timeLimit(.minutes(1)))
struct OpenPageTests {
    @Test func aCallThatThePageNeverAnswersHasAnEnd() async throws {
        let page = try OpenPage(session: .withBothTypes())
        var hasty = page
        hasty.limit = .milliseconds(50)
        var end: (any Error)?
        // Not awaited, so that a call without an end can't hold this test.
        Task { [hasty] in
            do { try await hasty.run("return new Promise(() => {})") } catch { end = error }
        }
        try await page.wait(for: "the end of the call") { end != nil }
        #expect(end as? OpenPage.Fault == .noAnswer)
    }

    @Test(arguments: [
        ("price-again", "", "hidden"),
        ("review", "control.style.visibility = 'hidden'", "hidden"),
        ("review", "control.style.opacity = 0", "hidden"),
        ("review", "control.style.cssText = 'width: 0; min-height: 0; height: 0; padding: 0'", "without a size"),
        ("review", "control.disabled = true", "switched off"),
        ("sell", "document.getElementById('fields').disabled = true", "switched off"),
        ("review", "document.getElementById('notice').hidden = false; "
            + "document.getElementById('notice').style.cssText = 'position: fixed; inset: 0'", "covered by notice"),
    ])
    func aTapFailsWhereAPersonCouldNotTap(id: String, change: String, obstacle: String) async throws {
        let page = try OpenPage(session: .withBothTypes())
        try await page.waitUntilItShows("Rp10.450")
        try await page.run("const control = document.getElementById(id); \(change)", ["id": id])
        await #expect(throws: OpenPage.Fault.unreachable(id, because: obstacle)) { try await page.tap(id) }
        await #expect(throws: OpenPage.Fault.unreachable(id, because: obstacle)) { try await page.type("1", into: id) }
        #expect(try await !page.shows("Masukkan jumlah."))
    }
}
