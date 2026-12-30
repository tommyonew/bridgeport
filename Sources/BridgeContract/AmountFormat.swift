import Foundation

/// How this version of the app writes an amount. The page gets the same four values, so both write the same text.
public struct AmountFormat: Hashable, Sendable {
    public let sign: String
    public let group: String
    public let decimal: String
    /// The least number of decimals that is shown. More digits are never cut off.
    public let decimals: Int

    public init(sign: String, group: String, decimal: String, decimals: Int) {
        self.sign = sign
        self.group = group
        self.decimal = decimal
        self.decimals = decimals
    }

    public func text(for amount: Amount) -> String {
        let parts = amount.text.split(separator: ".")
        let given = parts.count > 1 ? String(parts[1]) : ""
        let fraction = given + String(repeating: "0", count: max(0, decimals - given.count))
        return sign + grouped(parts[0]) + (fraction.isEmpty ? "" : decimal + fraction)
    }

    private func grouped(_ digits: Substring) -> String {
        var text = ""
        for (index, digit) in digits.enumerated() {
            if index > 0, (digits.count - index).isMultiple(of: 3) { text += group }
            text.append(digit)
        }
        return text
    }
}

extension AmountFormat {
    var json: JSON {
        .object([
            "sign": .text(sign), "group": .text(group), "decimal": .text(decimal), "decimals": .number(Decimal(decimals)),
        ])
    }
}
