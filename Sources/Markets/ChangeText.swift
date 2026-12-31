import Foundation

/// Where the percent sign stands.
public enum PercentSign: Hashable, Sendable {
    case beforeTheNumber, afterTheNumber
}

extension LocalVersion {
    /// The change of a price as the list shows it: `+1,25%` or `+%1,25`, and `0,00%` when there is none.
    public func changeText(for quote: Quote) -> String {
        let direction = quote.change > 0 ? "+" : quote.change < 0 ? "-" : ""
        return direction + changeWithoutSign(for: quote)
    }

    /// For VoiceOver, which needs a word instead of the sign.
    public func changeWithoutSign(for quote: Quote) -> String {
        let parts = quote.change.magnitude.description.split(separator: ".")
        let fraction = parts.count > 1 ? String(parts[1]) : ""
        let number = String(parts[0]) + format.decimal + fraction.padding(toLength: 2, withPad: "0", startingAt: 0)
        switch percentSign {
        case .beforeTheNumber: return "%" + number
        case .afterTheNumber: return number + "%"
        }
    }
}
