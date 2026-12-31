import AppKit
import BridgeContract
import Testing
import WebKit

/// What somebody sees, hears and sends.
@MainActor @Suite(.serialized, .timeLimit(.minutes(1)))
struct WhatAPersonMeetsTests {
    private let top = ["KOI", "Harga Rp10.450"]
    private let choices = ["Transaksi", "Beli", "Jual", "Jenis pesanan", "Market", "Limit"]

    private func openForm() async throws -> OpenPage {
        let page = try OpenPage(session: .withBothTypes())
        try await page.waitUntilItShows("Rp10.450")
        return page
    }

    @Test func beforeTheScriptRunsNothingCanBeTapped() async throws {
        let page = try OpenPage(session: .withBothTypes(), runsScripts: false)
        try await page.wait(for: "the document") {
            let isThere = try await page.run("return document.readyState === 'complete' && document.forms.length === 1")
            return isThere as? Bool == true
        }
        let controls = try await page.run(
            """
            const controls = [...document.querySelectorAll("button, input")];
            return controls.filter((control) => control.checkVisibility()).map(({ id }) => id);
            """)
        #expect(controls as? [String] == [])
        try await page.expectLines([])
    }

    @Test func theOpenFormShowsTheOrderAndNothingElse() async throws {
        let page = try await openForm()
        try await page.expectLines(top + choices + ["Jumlah", "Periksa pesanan"])
        #expect(try await page.run("return document.title") as? String == "Pesanan baru")
        #expect(try await page.marked() == ["buy", "market"])
        let isNoticeSeen = try await page.run("return document.getElementById('notice').checkVisibility()")
        #expect(isNoticeSeen as? Bool == false, "an empty card")
    }

    @Test func aChoiceIsMarkedAndSentAsItWasLastTapped() async throws {
        let page = try await openForm()
        for id in ["sell", "limit"] { try await page.tap(id) }
        #expect(try await page.marked() == ["sell", "limit"])
        try await page.expectLines(top + choices + ["Jumlah", "Harga limit", "Periksa pesanan"])
        for id in ["buy", "market"] { try await page.tap(id) }
        #expect(try await page.marked() == ["buy", "market"])
        try await page.expectLines(top + choices + ["Jumlah", "Periksa pesanan"])

        try await page.type("1,5", into: "quantity")
        try await page.tap("review")
        try await page.wait(for: "an order") { !page.app.orders.isEmpty }
        #expect(page.app.orders.first?.side == .buy)
        #expect(page.app.orders.first?.limitPrice == nil)
    }

    @Test func thePageOpensInTheLanguageOfThePhoneAndSaysWhenTheAppIsSilent() async throws {
        let page = try OpenPage(session: .withBothTypes(), languages: ["tr-XX", "id"])
        page.app.isSilent = true
        try await page.waitUntilItShows("Emir formu açılıyor…")
        try await page.expectLines(["Emir formu açılıyor…"])
        #expect(try await page.language() == "tr")
        #expect(try await page.run("return document.title") as? String == "Yeni emir")

        try await page.waitUntilItShows("Uygulama yanıt vermedi.")
        try await page.expectLines(["Uygulama yanıt vermedi.", "Tekrar dene"])
        try await page.tap("start-again")
        try await page.expectLines(["Emir formu açılıyor…"])
        #expect(try await page.focus() == "opening")
        page.app.isSilent = false
        try await page.waitUntilItShows("Rp10.450")
        #expect(try await page.focus() == "price")
    }

    @Test func aPriceThatDidNotComeCanBeAskedForAgain() async throws {
        let page = try await openForm()
        page.app.refuseNext(.busy)
        try await page.send(.appActive(true))
        try await page.waitUntilItShows("Harga gagal diperbarui.")
        let form = choices + ["Jumlah", "Periksa pesanan"]
        try await page.expectLines(top + ["Harga gagal diperbarui.", "Coba lagi"] + form)
        page.app.price = try #require(Amount("10600"))
        try await page.tap("price-again")
        try await page.waitUntilItShows("Rp10.600")
        try await page.expectLines(["KOI", "Harga Rp10.600"] + form)
    }

    @Test(arguments: ["quantity", "limitPrice"])
    func aFieldSaysWhatIsWrongOnceItIsLeft(field: String) async throws {
        let page = try await openForm()
        try await page.tap("limit")
        #expect(try await page.description(of: field) == "")
        try await page.type("0", into: field, staying: true)
        #expect(try await page.description(of: field) == "")
        try await page.type("0", into: field)
        #expect(try await page.description(of: field) == "Masukkan angka lebih dari nol.")
        #expect(try await page.shows("Masukkan angka lebih dari nol."))
        #expect(try await page.attribute("aria-invalid", of: field) == "true")
        try await page.type("15", into: field, staying: true)
        let understood = field == "quantity" ? "Dibaca sebagai 15 KOI" : "Dibaca sebagai Rp15"
        #expect(try await page.description(of: field) == understood)
        #expect(try await page.attribute("aria-invalid", of: field) == "false")
    }

    @Test func theCursorStaysWhereThePersonTypes() async throws {
        let page = try await openForm()
        try await page.type("15", into: "quantity", staying: true)
        let cursor = try await page.run(
            """
            const field = document.getElementById("quantity");
            field.setSelectionRange(1, 1);
            document.execCommand("insertText", false, ",");
            return [field.value, String(field.selectionStart), String(field.selectionEnd)];
            """)
        #expect(cursor as? [String] == ["1,5", "2", "2"])
        #expect(try await page.shows("Dibaca sebagai 1,5 KOI"))
    }

    @Test func aConfirmedOrderStaysUntilTheNextOneBegins() async throws {
        let page = try await openForm()
        try await page.type("1,5", into: "quantity")
        try await page.tap("review")
        try await page.wait(for: "an order") { !page.app.orders.isEmpty }
        page.app.endReview(.confirmed(total: try #require(Amount("15675"))))
        // The text that WebKit gives has spaces where these lines end.
        let end = ["Pesanan dikonfirmasi. Beli: 1,5 KOI Total: Rp15.675", "Kembali ke daftar harga", "Periksa pesanan"]
        try await page.waitUntilItShows("Pesanan dikonfirmasi.")
        try await page.expectLines(top + choices + ["Jumlah"] + end)
        let heights = try await page.run(
            """
            const text = document.createRange();
            text.selectNodeContents(document.getElementById("notice"));
            return new Set([...text.getClientRects()].map(({ top }) => top)).size;
            """)
        #expect(heights as? Int == 3, "one line for each part")

        try await page.tap("review")
        try await page.expectLines(top + choices + ["Jumlah", "Masukkan jumlah."] + end)
        try await page.type("2", into: "quantity", staying: true)
        try await page.expectLines(top + choices + ["Jumlah", "Dibaca sebagai 2 KOI", "Periksa pesanan"])
        #expect(page.app.orders.count == 1)
    }

    @Test func aDoubtStaysUntilThePersonBeginsANewOrder() async throws {
        let page = try await openForm()
        try await page.type("1,5", into: "quantity")
        try await page.reviewWithDoubt()
        try await page.type("2", into: "quantity")
        let doubt = "Aplikasi tidak menerima pesanan ini. Pesanan sebelumnya mungkin sudah dibuat. "
            + "Buat pesanan baru hanya jika Anda ingin memesan lagi."
        let end = ["Jumlah", "Dibaca sebagai 2 KOI", doubt, "Buat pesanan baru", "Periksa pesanan"]
        try await page.expectLines(top + choices + end)
        try await page.tap("new-order")
        try await page.expectLines(top + choices + ["Jumlah", "Periksa pesanan"])
    }

    /// A test can't hear VoiceOver, so it looks at what makes it speak: these places are read as soon as they change.
    @Test func whatChangesIsReadAloud() async throws {
        let page = try await openForm()
        let roles = try await page.run(
            """
            const places = [...document.querySelectorAll("[id][role]")];
            return Object.fromEntries(places.map(({ id, role }) => [id, role]));
            """)
        #expect(roles as? [String: String] == [
            "opening": "status", "price-note": "status", "close-problem": "status",
            "quantity-problem": "alert", "limitPrice-problem": "alert",
            "fields": "presentation", "types": "radiogroup",
        ])
    }

    /// Otherwise VoiceOver would read it again or lose its place.
    @Test func aTextThatIsStillRightIsNotWrittenAgain() async throws {
        let page = try await openForm()
        let changes = try await page.run(
            """
            const changes = [];
            const watch = new MutationObserver((records) => changes.push(...records));
            watch.observe(document.documentElement, { subtree: true, childList: true, characterData: true });
            const count = (price) => {
              window.bridge.receive({ v: 1, name: "price.changed", body: { symbol: "KOI", price } });
              return watch.takeRecords().map(({ target }) => target.id);
            };
            return [count("10450"), count("10500")];
            """)
        #expect(changes as? [[String]] == [[], ["price-amount"]])
    }

    @Test func aNumberIsTypedOnTheKeyboardForNumbers() async throws {
        let page = try await openForm()
        let fields = try await page.run(
            """
            return [...document.querySelectorAll("input:not([type=radio])")].map((field) =>
              [field.id, field.type, field.inputMode, field.getAttribute("autocorrect"), String(field.spellcheck),
                field.form.autocomplete].join(" "));
            """)
        #expect(fields as? [String] == ["quantity text decimal off false off", "limitPrice text decimal off false off"])
    }

    /// Labels are bold, notes keep a distance, cards have an edge, and a red line stands beside what is wrong.
    @Test func eachPartHasItsLook() async throws {
        let page = try await openForm()
        try await page.tap("limit")
        for field in ["quantity", "limitPrice"] { try await page.type("15", into: field) }
        try await page.send(.appActive(false))
        #expect(try await page.look("fontWeight", of: "#side, #type, label[for]") == ["600", "600", "600", "600"])
        #expect(try await page.look("marginTop", of: "#price-note, [id$=-understood]") == ["6px", "6px", "6px"])
        #expect(try await page.look("borderRadius", of: "section:has(h1), #notice") == ["12px", "12px"])
        for field in ["quantity", "limitPrice"] { try await page.type("abc", into: field) }
        #expect(try await page.look("borderLeftWidth", of: "[id$=-problem][role=alert]") == ["4px", "4px"])
    }

    @Test func theTextIsAsLargeAsThePersonHasSetIt() async throws {
        let page = try await openForm()
        let size = try await page.run("return getComputedStyle(document.documentElement).fontSize") as? String
        #expect(size == "\(Int(NSFont.preferredFont(forTextStyle: .body).pointSize))px")
    }
}
