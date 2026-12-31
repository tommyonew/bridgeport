import BridgeContract
import Testing

extension Session {
    /// As in the example of the spec.
    static func withBothTypes(sign: String = "Rp") throws -> Session {
        Session(
            language: .id, format: AmountFormat(sign: sign, group: ".", decimal: ",", decimals: 0),
            orderTypes: [.market, .limit], price: try #require(Amount("10450")))
    }

    static func withLimitOnly(price: String = "1250.5") throws -> Session {
        Session(
            language: .tr, format: AmountFormat(sign: "₺", group: ".", decimal: ",", decimals: 2),
            orderTypes: [.limit], price: try #require(Amount(price)))
    }
}
