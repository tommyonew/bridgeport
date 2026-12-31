import BridgeContract
import Foundation

extension AmountFormat {
    /// With other signs, a person or the page could read another amount. The page refuses more than 8 decimals.
    var isClear: Bool {
        [".", ","].contains(decimal) && [".", ",", " ", "\u{a0}", ""].contains(group) && group != decimal
            && (0...8).contains(decimals) && !sign.unicodeScalars.contains(where: \.changesANumber)
    }
}

extension Unicode.Scalar {
    /// A digit, a plus, any kind of minus, or a line break.
    fileprivate var changesANumber: Bool {
        properties.numericType != nil || self == "+" || properties.isDash || CharacterSet.newlines.contains(self)
    }
}

extension Amount {
    /// Whether a price can start here: with the decimals of the version, and high enough for a step to change it.
    func isAStart(decimals: Int) -> Bool {
        value.rounded(to: decimals) == value && moved(by: Prices.largestStep, decimals: decimals) > value
    }
}

extension Array where Element: Hashable {
    var areAllDifferent: Bool { Set(self).count == count }
}

extension String {
    var isBlank: Bool { allSatisfy(\.isWhitespace) }
}
