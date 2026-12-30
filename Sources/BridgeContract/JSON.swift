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
    /// Stands as `v` in every message.
    static let version = JSON.number(1)

    /// The contract needs three levels. More than eight are cut off, so that no page can use up the stack.
    private static let deepest = 8

    /// Reads a value as WebKit and `JSONSerialization` hand it over.
    public init(_ value: Any) {
        self.init(value, levelsLeft: JSON.deepest)
    }

    /// The value as WebKit takes it.
    public var object: Any {
        switch self {
        case .null, .other: NSNull()
        case .bool(let value): value
        case .number(let value): NSDecimalNumber(decimal: value)
        case .text(let value): value
        case .list(let values): values.map(\.object)
        case .object(let fields): fields.mapValues(\.object)
        }
    }

    private init(_ value: Any, levelsLeft: Int) {
        switch value {
        case is NSNull:
            self = .null
        case let number as NSNumber:
            self.init(number)
        case let text as String:
            self = .text(text)
        case let list as [Any] where levelsLeft > 0:
            self = .list(list.map { JSON($0, levelsLeft: levelsLeft - 1) })
        case let object as [String: Any] where levelsLeft > 0:
            self = .object(object.mapValues { JSON($0, levelsLeft: levelsLeft - 1) })
        default:
            self = .other
        }
    }

    /// `true` and `1` are both an `NSNumber`. Only the type behind it tells them apart.
    private init(_ number: NSNumber) {
        guard CFGetTypeID(number) != CFBooleanGetTypeID() else {
            self = .bool(number.boolValue)
            return
        }
        let value = number.decimalValue
        self = number.doubleValue.isFinite && !value.isNaN ? .number(value) : .other
    }
}
