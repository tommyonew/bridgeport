import Foundation

/// A message as it arrives or leaves, before anybody has checked it.
public enum JSON: Equatable, Sendable {
    case null
    case bool(Bool)
    /// The contract has only whole numbers. Amounts are text.
    case number(Int)
    case text(String)
    case list([JSON])
    case object([String: JSON])
    /// What the contract never holds: a date, a number with a fraction, or too many lists and objects.
    case other
}

extension JSON {
    /// Stands as `v` in every message.
    static let version = JSON.number(1)

    /// The contract needs four lists and objects in one message. After eight the rest is cut off. Otherwise a page
    /// could use up the stack with deep ones, or hours of time with one list that it holds many times.
    private static let mostContainers = 8

    /// Reads a value as WebKit and `JSONSerialization` hand it over.
    public init(_ value: Any) {
        var containersLeft = JSON.mostContainers
        self.init(value, &containersLeft)
    }

    /// The value as WebKit takes it.
    public var object: Any {
        switch self {
        case .null, .other: NSNull()
        case .bool(let value): value
        case .number(let value): value
        case .text(let value): value
        case .list(let values): values.map(\.object)
        case .object(let fields): fields.mapValues(\.object)
        }
    }

    private init(_ value: Any, _ containersLeft: inout Int) {
        switch value {
        case is NSNull:
            self = .null
        case let number as NSNumber:
            self.init(number)
        case let text as String:
            self = .text(text)
        case _ where containersLeft == 0:
            // Before the next two cases, because `as` already copies the whole list or object.
            self = .other
        case let list as [Any]:
            containersLeft -= 1
            self = .list(list.map { JSON($0, &containersLeft) })
        case let object as [String: Any]:
            containersLeft -= 1
            self = .object(object.mapValues { JSON($0, &containersLeft) })
        default:
            self = .other
        }
    }

    /// `true` and `1` are both an `NSNumber`. Only the type behind it tells them apart.
    private init(_ number: NSNumber) {
        if CFGetTypeID(number) == CFBooleanGetTypeID() {
            self = .bool(number.boolValue)
        } else {
            self = Int(exactly: number).map(JSON.number) ?? .other
        }
    }
}
