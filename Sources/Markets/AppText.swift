import BridgeContract

/// Every text of the native side. The order page has its own.
public enum AppText: String, CaseIterable, Sendable {
    case prices, coin, price, change, pricesPaused
    case formTitle, formLoading, formFailed, tryAgain
    case sheetTitle, side, buy, sell, quantity, total, confirm, cancel
    case priceRisk, noAdvice

    public func written(in language: Language) -> String { "" }
}
