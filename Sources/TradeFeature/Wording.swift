import BridgeContract
import Markets

/// The local version in the language of the phone. Every text and number on a native screen is written here.
struct Wording: Hashable, Sendable {
    let version: LocalVersion
    let language: Language

    /// - Parameter phone: The languages of the phone, best first, as in `Locale.preferredLanguages`.
    init(_ version: LocalVersion, phone: [String]) {
        self.version = version
        language = .en
    }

    func callAsFunction(_ text: AppText) -> String {
        ""
    }

    func money(_ amount: Amount) -> String {
        ""
    }
}
