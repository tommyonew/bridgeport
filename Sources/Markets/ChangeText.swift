import Foundation

/// Where the percent sign stands.
public enum PercentSign: Hashable, Sendable {
    case beforeTheNumber, afterTheNumber
}

extension LocalVersion {
    /// The change of a price as the list shows it: `+1,25%` or `+%1,25`, and `0,00%` when there is none.
    public func changeText(for quote: Quote) -> String {
        ""
    }
}
