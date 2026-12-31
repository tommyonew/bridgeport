import BridgeContract
import Testing
import WebKit

/// What seldom happens, and how the page looks when it does.
@MainActor @Suite(.serialized, .timeLimit(.minutes(1)))
struct PageEdgeTests {
    @Test func aSessionThatWasRefusedCanBeAskedForAgain() async throws {
        let page = try OpenPage(session: .withBothTypes())
        page.app.refuseNext(.badBody)
        try await page.wait(for: "the button") {
            try await page.shows("Try again")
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
        try await page.reviewWithDoubt()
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
        try await page.reviewWithDoubt()
        try await page.send(.appActive(false))
        try await page.waitUntilItShows("Yeni emir ver")
        let margin = textSize == 53 ? "8px" : "16px"
        #expect(try await page.look("paddingLeft", of: "body") == [margin], "a large text needs the room")
        #expect(try await page.layoutFaults() == [])
    }

    @Test(arguments: [13, 17, 53])
    func theWayBackFitsOnTheSmallestScreenToo(textSize: Int) async throws {
        let page = try OpenPage(session: .withLimitOnly(price: "26.80"), width: 320)
        try await page.waitUntilItShows("26,80")
        try await page.run("document.documentElement.style.fontSize = `${size}px`", ["size": textSize])
        try await page.type("26,75", into: "limitPrice")
        try await page.type("1,5", into: "quantity")
        try await page.tap("review")
        try await page.wait(for: "an order") { !page.app.orders.isEmpty }
        page.app.endReview(.confirmed(total: try #require(Amount("40.13"))))
        try await page.waitUntilItShows("Fiyatlara dön")
        page.app.loseNext()
        try await page.tap("close")
        try await page.waitUntilItShows("Uygulama yanıt vermedi.")
        #expect(try await page.layoutFaults() == [])
    }
}
