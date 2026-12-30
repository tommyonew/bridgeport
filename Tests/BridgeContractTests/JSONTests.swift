import Foundation
import Testing

@testable import BridgeContract

@Test func aMessageKeepsTheTypesOfItsValues() throws {
    let text = #"{"flag": true, "one": 1, "text": "1", "none": null, "list": [false, 0]}"#
    let message = JSON(try JSONSerialization.jsonObject(with: Data(text.utf8)))
    #expect(message == .object([
        "flag": .bool(true), "one": .number(1), "text": .text("1"), "none": .null, "list": .list([.bool(false), .number(0)]),
    ]))
}

@Test(arguments: [Date(timeIntervalSince1970: 0), Double.infinity, Double.nan, 1e300, 1.5, 1.0.nextUp] as [any Sendable])
func aValueThatTheContractNeverHoldsIsKeptApart(value: any Sendable) {
    #expect(JSON(["value": value]) == .object(["value": .other]))
}

/// Reading goes one step down for each level. Without an end, a page could use up the stack of the app.
@Test func aMessageNestedTooDeeplyIsCutOff() {
    var nested: Any = "end"
    for _ in 0..<100 { nested = [nested] }
    var rest = JSON(nested)
    var levels = 0
    while case .list(let values) = rest, let first = values.first {
        rest = first
        levels += 1
    }
    #expect(levels == 8)
    #expect(rest == .other)
}

@Test func anObjectNestedTooDeeplyIsCutOff() {
    var nested: Any = "end"
    for _ in 0..<100 { nested = ["next": nested] }
    var rest = JSON(nested)
    var levels = 0
    while case .object(let fields) = rest, let next = fields["next"] {
        rest = next
        levels += 1
    }
    #expect(levels == 8)
    #expect(rest == .other)
}

/// A page can put the same list into a list many times. WebKit hands over one list, but here each one is a copy.
/// So a short message could keep the app busy for hours.
@Test func aListThatIsHeldManyTimesIsNotCopiedEachTime() {
    var shared: Any = "end"
    for _ in 0..<8 { shared = [shared, shared, shared, shared] }
    #expect(numberOfLists(in: JSON(shared)) == 8)
}

private func numberOfLists(in json: JSON) -> Int {
    guard case .list(let values) = json else { return 0 }
    return values.reduce(1) { $0 + numberOfLists(in: $1) }
}
