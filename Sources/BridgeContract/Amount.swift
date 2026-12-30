import Foundation

/// An amount of money or of coins, never below zero. In a message it is text, so no digit is lost on the way.
public struct Amount: Hashable, Sendable {
    public let value: Decimal

    public init?(_ text: String) {
        guard Amount.isWellFormed(text), let value = Decimal(string: text) else { return nil }
        self.value = value
    }

    /// Nil when the value doesn't fit into a message.
    public init?(_ value: Decimal) {
        self.init(value.description)
    }

    init?(_ json: JSON) {
        guard case .text(let text) = json else { return nil }
        self.init(text)
    }

    /// The amount as it stands in a message.
    public var text: String { value.description }
}

extension Amount {
    /// Looks at bytes, because `Character.isNumber` is also true for digits of other scripts.
    private static func isWellFormed(_ text: String) -> Bool {
        let parts = text.utf8.split(separator: UInt8(ascii: "."), omittingEmptySubsequences: false)
        let digits = UInt8(ascii: "0")...UInt8(ascii: "9")
        guard parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy(digits.contains) }) else { return false }
        let whole = parts[0]
        let hasLeadingZero = whole.count > 1 && whole.first == UInt8(ascii: "0")
        guard whole.count <= 12, !hasLeadingZero else { return false }
        return parts.count == 1 || (parts.count == 2 && parts[1].count <= 8)
    }
}
