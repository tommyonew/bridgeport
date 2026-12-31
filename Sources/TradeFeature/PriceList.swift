import BridgeContract
import Foundation
import Markets

/// What stands in the list, as plain texts.
struct PriceList: Hashable {
    let rows: [PriceRow]

    init(_ quotes: [Quote], _ wording: Wording) {
        rows = quotes.map { PriceRow($0, wording) }
    }

    /// Only these have to be configured again. The coins and their order are always the same.
    func changes(since old: PriceList) -> [Symbol] {
        zip(rows, old.rows).filter { $0 != $1 }.map(\.0.symbol)
    }
}

struct PriceRow: Hashable {
    let symbol: Symbol
    let name: String
    let price: String
    let change: String
    /// VoiceOver reads the row as one thing: first which coin it is, then how it stands.
    let spokenName: String
    let spokenPrice: String

    init(_ quote: Quote, _ wording: Wording) {
        symbol = quote.coin.symbol
        name = quote.coin.name
        price = wording.money(quote.price)
        change = wording.version.changeText(for: quote)
        spokenName = "\(name), \(symbol.rawValue)"
        // Some voices say nothing for a minus, so a fall would sound like a rise.
        let direction: AppText = quote.change > 0 ? .up : quote.change < 0 ? .down : .change
        spokenPrice = """
            \(wording(.price)) \(price), \(wording(direction)) \(wording.version.changeWithoutSign(for: quote))
            """
    }
}
