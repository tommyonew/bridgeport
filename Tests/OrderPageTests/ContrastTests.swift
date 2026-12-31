import AppKit
import BridgeContract
import Testing
import WebKit

@MainActor @Suite(.serialized, .timeLimit(.minutes(1)))
struct ContrastTests {
    /// WCAG 1.4.11 asks for 3 to 1 where a line alone shows that something can be tapped or filled.
    @Test(arguments: [NSAppearance.Name.aqua, .darkAqua])
    func theBorderOfAFieldAndOfAChoiceStandsOut(look: NSAppearance.Name) async throws {
        let page = try OpenPage(session: .withBothTypes())
        page.webView.appearance = NSAppearance(named: look)
        try await page.waitUntilItShows("Rp10.450")
        try await page.tap("limit")
        try await page.type("abc", into: "limitPrice")
        let isDark = try await page.run(
            "return getComputedStyle(document.documentElement).backgroundColor.match(/\\d+/)[0] < 128") as? Bool
        #expect(isDark == (look == .darkAqua))

        let contrasts = try #require(try await page.run(measuring) as? [String: Double])
        #expect(contrasts.keys.sorted() == ["buy", "letters", "limit", "limitPrice", "market", "quantity", "sell"])
        #expect(contrasts.filter { $0.value < 3 } == [:])
    }

    /// The least contrast of each border with what is on either side of it, and the one of the letters of the page.
    private let measuring = """
        const numbers = (color) => color.match(/[\\d.]+/g).map(Number);
        const over = ([red, green, blue, share = 1], below) =>
          [red, green, blue].map((part, index) => part * share + below[index] * (1 - share));
        const light = (color) => {
          const [red, green, blue] = color.map((part) => part / 255)
            .map((part) => part <= 0.04045 ? part / 12.92 : ((part + 0.055) / 1.055) ** 2.4);
          return 0.2126 * red + 0.7152 * green + 0.0722 * blue;
        };
        const contrast = (one, other) => {
          const [darker, lighter] = [light(one), light(other)].sort((first, second) => first - second);
          return (lighter + 0.05) / (darker + 0.05);
        };
        const root = getComputedStyle(document.documentElement);
        const page = numbers(root.backgroundColor);
        const least = (field) => {
          const { backgroundColor, borderTopColor, borderTopStyle, borderTopWidth } = getComputedStyle(field);
          if (borderTopStyle !== "solid" || parseFloat(borderTopWidth) < 1) return 0;
          const inside = numbers(backgroundColor);
          const border = over(numbers(borderTopColor), inside);
          return Math.min(contrast(border, inside), contrast(border, page));
        };
        const borders = [...document.querySelectorAll("input")].map((field) => [field.id, least(field)]);
        return Object.fromEntries([["letters", contrast(over(numbers(root.color), page), page)], ...borders]);
        """
}
