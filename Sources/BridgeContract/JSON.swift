import Foundation

/// A message as it arrives or leaves, before anybody has checked it.
public enum JSON: Equatable, Sendable {
    case null
    case bool(Bool)
    case number(Decimal)
    case text(String)
    case list([JSON])
    case object([String: JSON])
    /// What the contract never holds: a date, an endless number, or an object nested too deeply.
    case other
}

extension JSON {
    public init(_ value: Any) {
        self = .other
    }
}
