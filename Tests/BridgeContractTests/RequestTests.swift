import Foundation
import Testing

@testable import BridgeContract

/// What the valid examples mean, typed in by hand.
private func meaning(of file: String) throws -> Request? {
    let koi = try #require(Symbol(rawValue: "KOI"))
    let id = try #require(OrderID("3f2b8c1e-5d47-4a90-9b6e-0c7d1a2e4f58"))
    let quantity = try #require(Amount("1.5"))
    let limitPrice = try #require(Amount("10400.25"))
    return switch file {
    case "request-session-start": .sessionStart(koi)
    case "request-price-read": .priceRead(koi)
    case "request-page-close": .pageClose
    case "request-order-review-market":
        .orderReview(Order(id: id, symbol: koi, side: .buy, quantity: quantity, limitPrice: nil))
    case "request-order-review-limit":
        .orderReview(Order(id: id, symbol: koi, side: .sell, quantity: quantity, limitPrice: limitPrice))
    default: nil
    }
}

private func result(of message: JSON) -> Result<Request, BridgeError> {
    Result { () throws(BridgeError) in try Request(message) }
}

@Test func everyExampleGivesTheResultItNames() throws {
    let examples = try Example.all(.request)
    #expect(examples.count > 25)
    for example in examples {
        let message = try #require(example.message, "\(example.file)")
        if let error = example.error {
            #expect(result(of: message) == .failure(error), "\(example.file)")
        } else {
            let expected = try #require(try meaning(of: example.file), "\(example.file) has no meaning in this test yet")
            #expect(result(of: message) == .success(expected), "\(example.file)")
        }
    }
}

@Test func errorsAreCheckedInTheOrderOfTheSpec() throws {
    let wrong: JSON = .object(["symbol": .number(5)])
    let right: JSON = .object(["symbol": .text("KOI")])
    func answer(_ version: Int, _ name: String, _ body: JSON) -> Result<Request, BridgeError> {
        result(of: .object(["v": .number(version), "name": .text(name), "body": body]))
    }
    #expect(answer(2, "wallet.read", wrong) == .failure(.badVersion))
    #expect(answer(1, "wallet.read", wrong) == .failure(.unknownMessage))
    #expect(answer(1, "price.read", wrong) == .failure(.badBody))
    #expect(answer(1, "price.read", right) == .success(.priceRead(try #require(Symbol(rawValue: "KOI")))))
}

@Test func aMessageOfAnySizeGetsTheErrorOfTheSpec() {
    let long = String(repeating: "KOI", count: 1000)
    let many = Dictionary(uniqueKeysWithValues: (0..<1000).map { ("f\($0)", long) })
    func answer(_ version: Any, _ name: String, _ body: Any, _ rest: [String: String] = [:]) -> Result<Request, BridgeError> {
        result(of: JSON((["v": version, "name": name, "body": body] as [String: Any]).merging(rest) { $1 }))
    }
    let koi = ["symbol": "KOI"]
    #expect(answer(long, "price.read", koi) == .failure(.badVersion))
    #expect(answer(2, "price.read", koi, many) == .failure(.badVersion))
    #expect(answer(1, long, koi) == .failure(.unknownMessage))
    #expect(answer(1, "wallet.read", koi, many) == .failure(.unknownMessage))
    #expect(answer(1, "price.read", koi, many) == .failure(.badBody))
    #expect(answer(1, "price.read", many) == .failure(.badBody))
    #expect(answer(1, "price.read", ["symbol": long]) == .failure(.badBody))
    #expect(answer(1, "price.read", Array(repeating: long, count: 1000)) == .failure(.badBody))
}

@Test func anUnknownFieldIsRefused() throws {
    let valid = try Example.all(.request).filter { $0.error == nil }
    #expect(Set(valid.map(\.of)) == Set(Request.Name.allCases.map(\.rawValue)))
    for example in valid {
        guard case .object(let fields)? = example.message, case .object(let body)? = fields["body"] else {
            Issue.record("\(example.file) has no body")
            continue
        }
        let inside = fields.merging(["body": .object(body.merging(["note": .text("x")]) { $1 })]) { $1 }
        let outside = fields.merging(["note": .text("x")]) { $1 }
        #expect(result(of: .object(inside)) == .failure(.badBody), "\(example.file)")
        #expect(result(of: .object(outside)) == .failure(.badBody), "\(example.file)")
    }
}

@Test(arguments: [JSON.null, .bool(true), .number(1), .text("price.read"), .list([]), .object([:]), .other])
func aMessageThatIsNoObjectWithAVersionIsRefused(message: JSON) {
    #expect(result(of: message) == .failure(.badVersion))
}

@Test func aSymbolHasTwoToSixCapitalLetters() {
    for text in ["KO", "KOI", "KOIKOI"] {
        #expect(Symbol(rawValue: text)?.rawValue == text)
    }
    for text in ["", "K", "KOIKOIK", "koi", "KÖI", "KO1", "KO ", "ＫＯＩ"] {
        #expect(Symbol(rawValue: text) == nil, "\(text)")
    }
}

@Test func theSameNumberInCapitalLettersIsTheSameOrder() throws {
    let small = try #require(OrderID("3f2b8c1e-5d47-4a90-9b6e-0c7d1a2e4f58"))
    #expect(OrderID("3F2B8C1E-5D47-4A90-9B6E-0C7D1A2E4F58") == small)
    #expect(OrderID("3f2b8c1e-5d47-4a90-9b6e-0c7d1a2e4f59") != small)
}

/// Foundation reads a UUID up to the first zero byte and ignores the rest.
@Test func aNumberWithSomethingBehindItIsNoOrderNumber() {
    #expect(OrderID("3f2b8c1e-5d47-4a90-9b6e-0c7d1a2e4f58\0junk") == nil)
}

@Test func onlyAnOrderWithALimitPriceIsALimitOrder() throws {
    let id = try #require(OrderID("3f2b8c1e-5d47-4a90-9b6e-0c7d1a2e4f58"))
    let koi = try #require(Symbol(rawValue: "KOI"))
    let one = try #require(Amount("1"))
    #expect(Order(id: id, symbol: koi, side: .buy, quantity: one, limitPrice: nil).type == .market)
    #expect(Order(id: id, symbol: koi, side: .buy, quantity: one, limitPrice: one).type == .limit)
}
