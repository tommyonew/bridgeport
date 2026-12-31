import BridgeContract
import Foundation

extension AmountFormat {
    /// With other signs, a person or the page could read another amount. The page refuses more than 8 decimals.
    var isClear: Bool {
        [".", ","].contains(decimal) && [".", ",", " ", "\u{a0}", ""].contains(group) && group != decimal
            && (0...8).contains(decimals) && isClearSign
    }

    /// Without any sign, or with a letter or the sign of a currency, and with nothing that belongs to a number.
    private var isClearSign: Bool {
        let scalars = sign.unicodeScalars
        let isASign = scalars.contains { $0.properties.isAlphabetic || $0.properties.generalCategory == .currencySymbol }
        return (sign.isEmpty || isASign) && !scalars.contains(where: \.changesANumber)
    }
}

extension Unicode.Scalar {
    /// A digit, any kind of plus or minus, a line break, or a hidden mark, which could turn the text around.
    fileprivate var changesANumber: Bool {
        let kinds: [Unicode.GeneralCategory] = [.mathSymbol, .control, .format, .lineSeparator, .paragraphSeparator]
        return properties.numericType != nil || properties.isDash || kinds.contains(properties.generalCategory)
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
