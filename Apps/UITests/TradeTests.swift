import XCTest

/// What a person does. The expected texts and amounts are typed in here, and not read from the app.
@MainActor final class TradeTests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func test_buyInTheIndonesianVersion() throws {
        let app = XCUIApplication.launch(.indonesia)
        app.staticTexts["Daftar harga"].expectToExist()
        let koi = app.cells["Koi, KOI"]
        XCTAssertEqual(koi.value as? String, "Harga Rp10.450, Perubahan 0,00%")
        XCTAssertEqual(try app.textsSeen().count { $0 == "0,00%" }, 6, "each row shows its change")
        koi.tap()
        app.navigationBars["Pesanan baru"].expectToExist()
        app.type("1,5", into: "Jumlah")
        app.buttons["Periksa pesanan"].tap()

        app.staticTexts["Periksa pesanan Anda"].expectToExist()
        app.expectSheet([
            ("Transaksi", "Beli"), ("Koin", "KOI"), ("Jumlah", "1,5 KOI"), ("Harga", "Rp10.450"),
            ("Total", "Rp15.675"),
        ])
        app.staticTexts["Harga dapat turun maupun naik."].expectToExist()
        app.buttons["Konfirmasi"].tap()
        app.staticTexts["Periksa pesanan Anda"].expectToGo()
        app.onPage("Pesanan dikonfirmasi.").expectToExist()
        app.onPage("Total: Rp15.675").expectToExist()
        app.buttons["Kembali ke daftar harga"].tap()
        koi.expectToExist()
        app.navigationBars["Pesanan baru"].expectToGo()
    }

    func test_limitOrderInTheTurkishVersion() {
        let app = XCUIApplication.launch(.turkey)
        app.staticTexts["Fiyatlar"].expectToExist()
        let koi = app.cells["Koi, KOI"]
        XCTAssertEqual(koi.value as? String, "Fiyat ₺26,80, Değişim %0,00")
        koi.tap()
        app.onPage("Alış").expectToExist()
        XCTAssertFalse(app.onPage("Piyasa").exists, "a market order is not offered here")
        app.type("10", into: "Miktar")
        app.type("26,5", into: "Limit fiyatı")
        app.buttons["Emri kontrol et"].tap()

        app.staticTexts["Emrinizi kontrol edin"].expectToExist()
        app.expectSheet([
            ("İşlem", "Alış"), ("Coin", "KOI"), ("Miktar", "10 KOI"), ("Fiyat", "₺26,50"), ("Toplam", "₺265,00"),
        ])
        app.staticTexts["Fiyatlar yükselebileceği gibi düşebilir de."].expectToExist()
        app.staticTexts["Bu bir yatırım tavsiyesi değildir."].expectToExist()
        app.buttons["Onayla"].tap()
        app.onPage("Emir onaylandı.").expectToExist()
        app.onPage("Toplam: ₺265,00").expectToExist()
    }

    /// An order that the app has stored gets its answer again without a sheet. So a sheet for the same order, which the
    /// person hasn't touched in between, proves that none was stored.
    func test_cancelLeavesNoOrder() {
        let app = XCUIApplication.launch(.indonesia)
        app.cells["Koi, KOI"].tap()
        app.type("1,5", into: "Jumlah")
        let review = app.buttons["Periksa pesanan"]
        let title = app.staticTexts["Periksa pesanan Anda"]
        let cancelled = app.onPage("Dibatalkan. Pesanan ini tidak dibuat.")

        review.tap()
        title.expectToExist()
        app.buttons["Batal"].tap()
        title.expectToGo()
        cancelled.expectToExist()

        review.tap()
        title.expectToExist()
        let top = title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        top.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        title.expectToGo()
        cancelled.expectToExist()

        review.tap()
        title.expectToExist()
        app.buttons["Konfirmasi"].tap()
        app.onPage("Pesanan dikonfirmasi.").expectToExist()
    }
}
