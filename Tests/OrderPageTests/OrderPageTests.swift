import BridgeContract
import Testing
import WebKit

/// One after the other, because each test has a web process of its own.
@MainActor @Suite(.serialized, .timeLimit(.minutes(1)))
struct OrderPageTests {
    @Test func theFormStartsAndAsksForAReview() async throws {
        let page = try OpenPage(session: .withBothTypes())
        try await page.waitUntilItShows("Rp10.450")
        #expect(try await page.language() == "id")
        try await page.type("1,5", into: "quantity")
        try await page.waitUntilItShows("Dibaca sebagai 1,5 KOI")
        try await page.tap("review")
        #expect(try await page.isSwitchedOff("review"))
        try await page.waitUntilItShows("Menunggu konfirmasi Anda…")

        let order = try #require(page.app.orders.first)
        #expect(order.symbol.rawValue == "KOI")
        #expect(order.side == .buy)
        #expect(order.quantity == Amount("1.5"))
        #expect(order.limitPrice == nil)
        #expect(try await page.isSwitchedOff("quantity"))

        page.app.endReview(.confirmed(total: try #require(Amount("15675"))))
        try await page.waitUntilItShows("Total: Rp15.675")
        #expect(try await page.focus() == "notice")
        #expect(try await page.value(of: "quantity") == "")
        #expect(page.app.orders.count == 1)
        #expect(page.app.unreadable == [])
    }

    @Test func everyFieldHasALabel() async throws {
        let page = try OpenPage(session: .withBothTypes())
        try await page.waitUntilItShows("Rp10.450")
        let labels = try await page.run(
            """
            return [...document.querySelectorAll("input, button")].map((control) => {
              const group = control.closest("[role=radiogroup]")?.getAttribute("aria-labelledby");
              const title = group && document.getElementById(group).textContent;
              const label = control.labels?.[0]?.textContent ?? control.textContent;
              return [title, label].filter((text) => text !== undefined).map((text) => text.trim()).join(": ");
            });
            """)
        #expect(labels as? [String] == [
            "Coba lagi", "Coba lagi", "Transaksi: Beli", "Transaksi: Jual", "Jenis pesanan: Market",
            "Jenis pesanan: Limit", "Jumlah", "Harga limit", "Buat pesanan baru", "Kembali ke daftar harga",
            "Periksa pesanan",
        ])
        let missing = try await page.run(
            """
            return [...document.querySelectorAll("[aria-describedby]")]
              .flatMap((field) => field.getAttribute("aria-describedby").split(" "))
              .filter((id) => document.getElementById(id) === null);
            """)
        #expect(missing as? [String] == [])
    }

    @Test func aLimitOrderToSellIsSentWithItsPrice() async throws {
        let page = try OpenPage(session: .withBothTypes())
        try await page.waitUntilItShows("Rp10.450")
        for id in ["sell", "limit"] { try await page.tap(id) }
        try await page.waitUntilItShows("Harga limit")
        try await page.type("0,125", into: "quantity")
        try await page.type("10500", into: "limitPrice")
        try await page.tap("review")
        try await page.wait(for: "an order") { !page.app.orders.isEmpty }
        let order = try #require(page.app.orders.first)
        #expect(order.side == .sell)
        #expect(order.quantity == Amount("0.125"))
        #expect(order.limitPrice == Amount("10500"))
    }

    @Test func afterAConfirmedOrderThePageAsksOnceToBeClosed() async throws {
        let page = try OpenPage(session: .withBothTypes())
        try await page.waitUntilItShows("Rp10.450")
        try await page.type("1,5", into: "quantity")
        #expect(try await !page.shows("Kembali ke daftar harga"))
        try await page.tap("review")
        try await page.wait(for: "an order") { !page.app.orders.isEmpty }
        page.app.endReview(.confirmed(total: try #require(Amount("15675"))))
        try await page.waitUntilItShows("Kembali ke daftar harga")
        page.app.loseNext()
        try await page.tap("close")
        try await page.waitUntilItShows("Aplikasi tidak merespons.")
        #expect(try await page.look("marginTop", of: "#close-problem") == ["6px"])
        #expect(try await !page.shows("Masukkan jumlah."), "closing reviews nothing")
        for _ in 1...2 { try await page.tap("close") }
        try await page.wait(for: "the next question") { page.app.requests.count == 4 }
        #expect(try await page.attribute("aria-disabled", of: "close") == "true")
        #expect(page.app.requests.count == 4)
        #expect(page.app.requests.suffix(2) == [.pageClose, .pageClose])
        #expect(page.app.unreadable == [])
    }

    @Test func onlyWhatTheAppAllowsIsOffered() async throws {
        let page = try OpenPage(session: .withLimitOnly())
        try await page.waitUntilItShows("₺1.250,50")
        let hidden = try await page.run(
            "return ['types', 'limitPrice-row'].filter((id) => !document.getElementById(id).checkVisibility())")
        #expect(hidden as? [String] == ["types"])
        #expect(try await page.language() == "tr")
    }

    @Test func aWrongFieldSaysWhyAndTakesTheFocus() async throws {
        let page = try OpenPage(session: .withBothTypes())
        try await page.waitUntilItShows("Rp10.450")
        #expect(try await page.attribute("aria-invalid", of: "quantity") == "false")
        try await page.tap("review")
        try await page.waitUntilItShows("Masukkan jumlah.")
        #expect(try await page.focus() == "quantity")
        #expect(try await page.attribute("aria-invalid", of: "quantity") == "true")
        try await page.type("1.250", into: "quantity")
        try await page.waitUntilItShows("Tulis 1250 atau 1,25.")
        try await page.type("1250", into: "quantity")
        try await page.waitUntilItShows("Dibaca sebagai 1.250 KOI")
        #expect(try await page.attribute("aria-invalid", of: "quantity") == "false")
        #expect(page.app.orders == [])
    }

    @Test func thePriceFollowsTheAppAndPausesWithIt() async throws {
        let page = try OpenPage(session: .withBothTypes())
        try await page.waitUntilItShows("Rp10.450")
        let koi = try #require(Symbol(rawValue: "KOI"))
        try await page.send(.priceChanged(koi, try #require(Amount("10475"))))
        try await page.waitUntilItShows("Rp10.475")
        try await page.send(.appActive(false))
        try await page.waitUntilItShows("Harga sedang dijeda.")
        page.app.price = try #require(Amount("10600"))
        try await page.send(.appActive(true))
        try await page.waitUntilItShows("Rp10.600")
        #expect(page.app.requests.last == .priceRead(koi))

        page.app.refuseNext(.busy)
        try await page.send(.appActive(true))
        try await page.waitUntilItShows("Harga gagal diperbarui.")
        try await page.tap("price-again")
        try await page.wait(for: "the next question") { page.app.requests.count == 4 }
        #expect(try await page.focus() == "price")
    }
}
