import BridgeContract
import Foundation
import Markets
import Testing

/// Texts that are right although they are the same as in English.
private let sameAsInEnglish: [Language: Set<AppText>] = [
    .id: [.total],
    .tr: [.coin],
]

@Test(arguments: Language.allCases)
func everyTextExistsInEveryLanguage(language: Language) {
    let empty = AppText.allCases.filter {
        $0.written(in: language).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    #expect(empty == [], "\(language)")
    guard language != .en else { return }
    let same = AppText.allCases.filter { $0.written(in: language) == $0.written(in: .en) }
    #expect(Set(same) == sameAsInEnglish[language], "\(language)")
}

@Test func noTextIsTheSameInIndonesianAndTurkish() {
    #expect(AppText.allCases.filter { $0.written(in: .id) == $0.written(in: .tr) } == [])
}

@Test(arguments: [
    (AppText.formFailed, "The order form didn’t open."), (.tryAgain, "Try again"), (.confirm, "Confirm"),
    (.cancel, "Cancel"), (.priceRisk, "Prices can fall as well as rise."),
    (.noAdvice, "This is not investment advice."),
])
func theWordsOfTheSpecAreUsed(text: AppText, english: String) {
    #expect(text.written(in: .en) == english)
}

/// In English, Indonesian and Turkish. Two swapped words on the sheet could cost a person money, so each one is typed
/// in here.
private let rightWords: [AppText: [String]] = [
    .prices: ["Prices", "Daftar harga", "Fiyatlar"],
    .coin: ["Coin", "Koin", "Coin"],
    .price: ["Price", "Harga", "Fiyat"],
    .change: ["Change", "Perubahan", "Değişim"],
    .up: ["Up", "Naik", "Yükseliş"],
    .down: ["Down", "Turun", "Düşüş"],
    .formTitle: ["New order", "Pesanan baru", "Yeni emir"],
    .formLoading: ["Opening the order form…", "Membuka formulir pesanan…", "Emir formu açılıyor…"],
    .formFailed: ["The order form didn’t open.", "Formulir pesanan gagal dibuka.", "Emir formu açılamadı."],
    .tryAgain: ["Try again", "Coba lagi", "Tekrar dene"],
    .sheetTitle: ["Check your order", "Periksa pesanan Anda", "Emrinizi kontrol edin"],
    .side: ["Side", "Transaksi", "İşlem"],
    .buy: ["Buy", "Beli", "Alış"],
    .sell: ["Sell", "Jual", "Satış"],
    .quantity: ["Quantity", "Jumlah", "Miktar"],
    .total: ["Total", "Total", "Toplam"],
    .confirm: ["Confirm", "Konfirmasi", "Onayla"],
    .cancel: ["Cancel", "Batal", "Vazgeç"],
    .priceRisk: [
        "Prices can fall as well as rise.", "Harga dapat turun maupun naik.",
        "Fiyatlar yükselebileceği gibi düşebilir de.",
    ],
    .noAdvice: [
        "This is not investment advice.", "Ini bukan saran investasi.", "Bu bir yatırım tavsiyesi değildir.",
    ],
    .orderConfirmed: ["Order confirmed.", "Pesanan dikonfirmasi.", "Emir onaylandı."],
    .orderNotPlaced: ["This order was not placed.", "Pesanan ini tidak dibuat.", "Bu emir verilmedi."],
]

@Test(arguments: AppText.allCases)
func everyTextSaysWhatItsNameMeans(text: AppText) {
    #expect([Language.en, .id, .tr].map(text.written(in:)) == rightWords[text])
}
