import BridgeContract
import Testing

@testable import TradeFeature

extension OrderPageScreenTests {
    /// The page shows other numbers and another language, and the sheet doesn't care.
    @Test func theSheetShowsOnlyValuesOfTheApp() async throws {
        let test = try TestApp()
        test.app.comesToFront()
        let form = try await test.openForm()
        try await form.type("1,5", into: "quantity")
        try await form.webView().run(
            """
            document.getElementById("price-amount").textContent = "Rp1";
            document.getElementById("quantity-understood").textContent = "9 KOI";
            document.documentElement.lang = "tr";
            """)
        let sheet = try await form.review()
        let expected = SheetContent(
            title: "Periksa pesanan Anda",
            lines: [
                .init(label: "Transaksi", value: "Beli"), .init(label: "Koin", value: "KOI"),
                .init(label: "Jumlah", value: "1,5 KOI"), .init(label: "Harga", value: "Rp10.450"),
                .init(label: "Total", value: "Rp15.675"),
            ],
            notices: ["Harga dapat turun maupun naik."], confirm: "Konfirmasi", cancel: "Batal")
        #expect(sheet.content == expected)
        try await test.movePrices()
        #expect(test.app.list.rows.first?.price != "Rp10.450")
        #expect(form.screen.state.sheet?.content == expected, "nothing changes on an open sheet")
    }

    /// The app takes its price at the moment of the review, and 1.5 times 10426 is 15639.
    @Test func theSheetAndTheOrderHaveThePriceAfterAMove() async throws {
        let test = try TestApp()
        test.app.comesToFront()
        let form = try await test.openForm()
        try await test.movePrices()
        try await form.type("1,5", into: "quantity")
        let sheet = try await form.review()
        #expect(sheet.content.lines.suffix(2).map(\.value) == ["Rp10.426", "Rp15.639"])
        form.screen.confirm(sheet)
        let order = try #require(test.app.bridge.orders.values.first)
        #expect([order.price.text, order.total.text] == ["10426", "15639"])
        try await form.waitUntilItShows("Total: Rp15.639")
    }

    @Test func theSheetOfTheOtherVersionHasItsOwnFormatAndNotices() async throws {
        let test = try TestApp("turkey", phone: ["tr-TR"])
        let form = try await test.openForm("TEAPOT")
        try await form.tap("sell")
        try await form.type("1250,5", into: "quantity")
        try await form.type("3204,5", into: "limitPrice")
        let sheet = try await form.review()
        #expect(sheet.content == SheetContent(
            title: "Emrinizi kontrol edin",
            lines: [
                .init(label: "İşlem", value: "Satış"), .init(label: "Coin", value: "TEAPOT"),
                .init(label: "Miktar", value: "1.250,5 TEAPOT"), .init(label: "Fiyat", value: "₺3.204,50"),
                .init(label: "Toplam", value: "₺4.007.227,25"),
            ],
            notices: ["Fiyatlar yükselebileceği gibi düşebilir de.", "Bu bir yatırım tavsiyesi değildir."],
            confirm: "Onayla", cancel: "Vazgeç"))
    }

    @Test(arguments: [("buy", "Beli"), ("sell", "Jual")])
    func theSheetNamesTheSideThatThePersonHasChosen(side: String, word: String) async throws {
        let test = try TestApp()
        let form = try await test.openForm()
        try await form.tap(side)
        try await form.type("2", into: "quantity")
        let sheet = try await form.review()
        #expect(sheet.review.order.side.rawValue == side)
        #expect(sheet.content.lines.first?.value == word)
    }
}
