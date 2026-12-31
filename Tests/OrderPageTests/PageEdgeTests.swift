import BridgeContract
import Testing
import WebKit

/// What seldom happens, and how the page looks when it does.
@MainActor @Suite(.serialized)
struct PageEdgeTests {
    @Test func aSessionThatWasRefusedCanBeAskedForAgain() async throws {
        let page = try OpenPage(session: .withBothTypes())
        page.app.nextAnswer = .refused(.badBody)
        try await page.wait(for: "the button") {
            try await page.run("return document.getElementById('start-again')?.checkVisibility() ?? false") as? Bool == true
        }
        #expect(try await page.attribute("hidden", of: "form") != nil)
        try await page.tap("start-again")
        try await page.waitUntilItShows("Rp10.450")
        #expect(try await page.focus() == "price")
    }

    @Test func afterAnUnclearEndANewOrderCanBeBegun() async throws {
        let page = try OpenPage(session: .withBothTypes())
        try await page.waitUntilItShows("Rp10.450")
        try await page.type("1,5", into: "quantity")
        for _ in 1...2 { try await page.reviewInVain() }
        try await page.waitUntilItShows("Buat pesanan baru")
        try await page.tap("new-order")
        #expect(try await page.value(of: "quantity") == "")
        #expect(try await page.focus() == "quantity")
        try await page.type("1,5", into: "quantity")
        try await page.tap("review")
        try await page.wait(for: "the third order") { page.app.orders.count == 3 }
        let numbers = page.app.orders.map(\.id)
        #expect(numbers[0] == numbers[1])
        #expect(numbers[1] != numbers[2])
    }

    @Test func markupFromTheAppStaysText() async throws {
        let session = try Session.withBothTypes(sign: "<b id='bold'>Rp</b>")
        let page = try OpenPage(session: session)
        try await page.waitUntilItShows("<b id='bold'>Rp</b>10.450")
        #expect(try await page.run("return document.getElementById('bold') === null") as? Bool == true)
    }

    /// 53 points is the size of a text in the largest setting of iOS. On a Mac the system gives 13.
    @Test(arguments: [13, 17, 53])
    func nothingIsWiderThanTheSmallestScreenOrTooLowForAFinger(textSize: Int) async throws {
        let page = try OpenPage(session: .withLimitOnly(price: "999999999999.99999999"), width: 320)
        try await page.waitUntilItShows("999.999.999.999,99999999")
        try await page.run("document.documentElement.style.fontSize = `${size}px`", ["size": textSize])
        try await page.type("999999999999,99", into: "limitPrice")
        try await page.type("999999999999,99999999", into: "quantity")
        for _ in 1...2 { try await page.reviewInVain() }
        try await page.send(.appActive(false))
        try await page.waitUntilItShows("Yeni emir ver")
        let faults = try await page.run(
            """
            const seen = [...document.body.querySelectorAll("*")].filter((element) => element.checkVisibility());
            const isTooWide = (element) => {
              const content = document.createRange();
              content.selectNodeContents(element);
              return [element, content].some((part) => {
                const { left, right } = part.getBoundingClientRect();
                return left < -0.5 || right > innerWidth + 0.5;
              });
            };
            const isTooLow = (element) => element.matches("button, label:has(input), input:not([type=radio])")
              && element.getBoundingClientRect().height < 44;
            return [
              ...seen.filter(isTooWide).map((element) => `${element.id || element.tagName} is too wide`),
              ...seen.filter(isTooLow).map((element) => `${element.id || element.tagName} is too low`),
              ...(document.documentElement.scrollWidth > innerWidth ? ["the page scrolls sideways"] : []),
            ];
            """)
        #expect(faults as? [String] == [])
    }
}
