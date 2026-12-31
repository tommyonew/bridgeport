import BridgeContract
import Markets

/// The local version in the language of the phone. Every text and number on a native screen is written here.
struct Wording: Hashable, Sendable {
    let version: LocalVersion
    let language: Language

    /// - Parameter phone: The languages of the phone, best first, as in `Locale.preferredLanguages`.
    init(_ version: LocalVersion, phone: [String]) {
        self.version = version
        language = version.language(for: phone)
    }

    func callAsFunction(_ text: AppText) -> String {
        text.written(in: language)
    }

    func money(_ amount: Amount) -> String {
        version.format.text(for: amount)
    }

    /// Written like the money, but without its sign, and with no more decimals than it has. The page does the same.
    func quantity(_ amount: Amount, of symbol: Symbol) -> String {
        let format = AmountFormat(sign: "", group: version.format.group, decimal: version.format.decimal, decimals: 0)
        return "\(format.text(for: amount)) \(symbol.rawValue)"
    }

    func side(_ side: Side) -> String {
        switch side {
        case .buy: self(.buy)
        case .sell: self(.sell)
        }
    }
}
