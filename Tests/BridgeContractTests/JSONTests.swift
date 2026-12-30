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

@Test(arguments: [Date(timeIntervalSince1970: 0), Double.infinity, Double.nan] as [any Sendable])
func aValueThatJSONDoesNotHaveIsKeptApart(value: any Sendable) {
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
