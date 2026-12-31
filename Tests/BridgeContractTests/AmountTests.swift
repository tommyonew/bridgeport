import Foundation
import Testing

@testable import BridgeContract

@Test func anAmountIsTextAndNeverANumber() throws {
    #expect(Amount(JSON.number(10450)) == nil)
    let amount = try #require(Amount(JSON.text("10450")))
    #expect(amount.value == Decimal(10450))
}

@Test(arguments: ["999999999999.99999999", "0.00000001", "0.12345678", "100000000000", "0"])
func anAmountKeepsAllItsDigits(text: String) throws {
    let amount = try #require(Amount(text))
    #expect(amount.text == text)
}

@Test func anAmountIsWrittenInItsShortestForm() throws {
    #expect(try #require(Amount("1.50")).text == "1.5")
    #expect(Amount("1.50") == Amount("1.5"))
}

@Test func aResultThatDoesNotFitIntoAMessageIsNoAmount() throws {
    let largest = try #require(Amount("999999999999.99999999"))
    #expect(Amount(largest.value) == largest)
    #expect(Amount(largest.value + Decimal(sign: .plus, exponent: -8, significand: 1)) == nil)
    #expect(Amount(Decimal(sign: .plus, exponent: -9, significand: 1)) == nil)
    #expect(Amount(Decimal(-1)) == nil)
    #expect(Amount(Decimal.nan) == nil)
}

@Test func onlyTheAmountsOfTheContractAreRead() throws {
    let examples = try Example.all(.amount)
    #expect(examples.count > 20)
    for example in examples {
        let json = try #require(example.amount, "\(example.file)")
        #expect((Amount(json) == nil) == (example.error == .badBody), "\(example.file)")
    }
}
