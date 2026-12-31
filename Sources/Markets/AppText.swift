import BridgeContract

/// Every text of the native side. The order page has its own.
/// A text or a language that is missing here doesn't compile.
public enum AppText: CaseIterable, Sendable {
    case prices, coin, price, change, up, down
    case formTitle, formLoading, formFailed, tryAgain
    case sheetTitle, side, buy, sell, quantity, total, confirm, cancel
    case priceRisk, noAdvice
    case orderConfirmed, orderNotPlaced

    public func written(in language: Language) -> String {
        switch language {
        case .en: english
        case .id: indonesian
        case .tr: turkish
        }
    }
}

extension AppText {
    private var english: String {
        switch self {
        case .prices: "Prices"
        case .coin: "Coin"
        case .price: "Price"
        case .change: "Change"
        case .up: "Up"
        case .down: "Down"
        case .formTitle: "New order"
        case .formLoading: "Opening the order form…"
        case .formFailed: "The order form didn’t open."
        case .tryAgain: "Try again"
        case .sheetTitle: "Check your order"
        case .side: "Side"
        case .buy: "Buy"
        case .sell: "Sell"
        case .quantity: "Quantity"
        case .total: "Total"
        case .confirm: "Confirm"
        case .cancel: "Cancel"
        case .priceRisk: "Prices can fall as well as rise."
        case .noAdvice: "This is not investment advice."
        case .orderConfirmed: "Order confirmed."
        case .orderNotPlaced: "This order was not placed."
        }
    }

    private var indonesian: String {
        switch self {
        case .prices: "Daftar harga"
        case .coin: "Koin"
        case .price: "Harga"
        case .change: "Perubahan"
        case .up: "Naik"
        case .down: "Turun"
        case .formTitle: "Pesanan baru"
        case .formLoading: "Membuka formulir pesanan…"
        case .formFailed: "Formulir pesanan gagal dibuka."
        case .tryAgain: "Coba lagi"
        case .sheetTitle: "Periksa pesanan Anda"
        case .side: "Transaksi"
        case .buy: "Beli"
        case .sell: "Jual"
        case .quantity: "Jumlah"
        case .total: "Total"
        case .confirm: "Konfirmasi"
        case .cancel: "Batal"
        case .priceRisk: "Harga dapat turun maupun naik."
        case .noAdvice: "Ini bukan saran investasi."
        case .orderConfirmed: "Pesanan dikonfirmasi."
        case .orderNotPlaced: "Pesanan ini tidak dibuat."
        }
    }

    private var turkish: String {
        switch self {
        case .prices: "Fiyatlar"
        case .coin: "Coin"
        case .price: "Fiyat"
        case .change: "Değişim"
        case .up: "Yükseliş"
        case .down: "Düşüş"
        case .formTitle: "Yeni emir"
        case .formLoading: "Emir formu açılıyor…"
        case .formFailed: "Emir formu açılamadı."
        case .tryAgain: "Tekrar dene"
        case .sheetTitle: "Emrinizi kontrol edin"
        case .side: "İşlem"
        case .buy: "Alış"
        case .sell: "Satış"
        case .quantity: "Miktar"
        case .total: "Toplam"
        case .confirm: "Onayla"
        case .cancel: "Vazgeç"
        case .priceRisk: "Fiyatlar yükselebileceği gibi düşebilir de."
        case .noAdvice: "Bu bir yatırım tavsiyesi değildir."
        case .orderConfirmed: "Emir onaylandı."
        case .orderNotPlaced: "Bu emir verilmedi."
        }
    }
}
