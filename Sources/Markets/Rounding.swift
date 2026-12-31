import Foundation

extension Decimal {
    /// Half away from zero, also below zero.
    func rounded(to decimals: Int) -> Decimal {
        var value = self
        var result = Decimal()
        NSDecimalRound(&result, &value, decimals, .plain)
        return result
    }
}
