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
    /// What the contract never holds: a date, a number with a fraction, or anything too large.
    case other
}

extension JSON {
    /// Stands as `v` in every message.
    static let version = JSON.number(1)

    // A page can hold one long text or list many times in a short message. Here each one would be a copy, so whatever
    // is larger than the contract needs is kept apart unread. The contract needs four lists and objects in a message,
    // 36 characters in a text and six fields in an object.
    private static let mostContainers = 8
    private static let longest = 64

    /// Reads a value as WebKit and `JSONSerialization` hand it over.
    public init(_ value: Any) {
        var containersLeft = JSON.mostContainers
        if let message = value as? NSDictionary {
            // Of any width, because the version and the name are checked before the fields are counted.
            self.init(fieldsOf: message, &containersLeft)
        } else {
            self.init(value, &containersLeft)
        }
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

    /// Asks for the size before each `as`, because that already copies.
    private init(_ value: Any, _ containersLeft: inout Int) {
        switch value {
        case is NSNull:
            self = .null
        case let number as NSNumber:
            self.init(number)
        case let text as NSString where text.length <= JSON.longest:
            self = .text(text as String)
        case let list as NSArray where containersLeft > 0 && list.count <= JSON.longest:
            containersLeft -= 1
            self = .list(list.map { JSON($0, &containersLeft) })
        case let object as NSDictionary where containersLeft > 0 && object.count <= JSON.longest:
            self.init(fieldsOf: object, &containersLeft)
        default:
            self = .other
        }
    }

    private init(fieldsOf object: NSDictionary, _ containersLeft: inout Int) {
        containersLeft -= 1
        guard let fields = object as? [String: Any] else {
            self = .other
            return
        }
        self = .object(fields.mapValues { JSON($0, &containersLeft) })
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
