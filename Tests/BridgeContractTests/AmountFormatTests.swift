import Foundation
import Testing

@testable import BridgeContract

@Test func showsAnAmountAsInTheExamples() throws {
    let valid = try Example.all(.amount).filter { $0.error == nil }
    #expect(valid.count >= 10)
    for example in valid {
        let amount = try #require(example.amount.flatMap { Amount($0) }, "\(example.file)")
        let format = try #require(example.format.flatMap(AmountFormat.init(reading:)), "\(example.file)")
        #expect(format.text(for: amount) == example.text, "\(example.file)")
    }
}

extension AmountFormat {
    fileprivate init?(reading fields: [String: JSON]) {
        guard case .text(let sign)? = fields["sign"], case .text(let group)? = fields["group"],
            case .text(let decimal)? = fields["decimal"], case .number(let decimals)? = fields["decimals"]
        else { return nil }
        self.init(sign: sign, group: group, decimal: decimal, decimals: NSDecimalNumber(decimal: decimals).intValue)
    }
}
