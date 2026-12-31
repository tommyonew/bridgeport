import Foundation

/// The short name of a coin: 2 to 6 capital letters.
public struct Symbol: RawRepresentable, Hashable, Sendable {
    public let rawValue: String

    public init?(rawValue: String) {
        let letters = UInt8(ascii: "A")...UInt8(ascii: "Z")
        guard (2...6).contains(rawValue.utf8.count), rawValue.utf8.allSatisfy(letters.contains) else { return nil }
        self.rawValue = rawValue
    }
}

/// The number that the page gives to an order. The same number never leads to a second order.
public struct OrderID: Hashable, Sendable {
    /// Not the text, because a UUID in capital letters is still the same number.
    public let uuid: UUID

    public init?(_ text: String) {
        // Foundation stops at a zero byte, so the length has to be checked too.
        guard text.utf8.count == 36, let uuid = UUID(uuidString: text) else { return nil }
        self.uuid = uuid
    }

    init?(_ json: JSON) {
        guard case .text(let text) = json else { return nil }
        self.init(text)
    }
}

public enum Side: String, CaseIterable, Sendable {
    case buy, sell
}

public enum OrderType: String, CaseIterable, Sendable {
    case market, limit
}

/// The languages of the texts, by the codes that iOS and the browser use as well.
public enum Language: String, CaseIterable, Sendable {
    case en, id, tr
}

/// For `Symbol`, `Side` and `OrderType`, which are all plain words in a message.
extension RawRepresentable where RawValue == String {
    init?(_ json: JSON) {
        guard case .text(let text) = json else { return nil }
        self.init(rawValue: text)
    }
}
