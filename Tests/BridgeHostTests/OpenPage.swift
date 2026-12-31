import BridgeContract
import Testing

@testable import BridgeHost

/// A page that the app has just opened, and the made-up market behind it.
struct OpenPage {
    var host = BridgeHost()
    var visit: Visit
    var market: MarketSnapshot

    init(_ market: MarketSnapshot? = nil) throws {
        self.market = try market ?? madeUpMarket()
        visit = try #require(host.startVisit().visit)
    }

    mutating func send(_ message: Any, from sender: Sender = .page) -> [Action] {
        host.receive(message, from: sender, in: visit, market: market)
    }

    mutating func openSheet(_ message: Message = orderReview()) throws -> Review {
        try #require(send(message).sheet)
    }
}

extension [Action] {
    var visit: Visit? {
        for case .startVisit(let visit) in self { return visit }
        return nil
    }

    var sheet: Review? {
        for case .openSheet(let review) in self { return review }
        return nil
    }
}

/// Its total is quantity times price, and 0 when that is less than a half.
func madeUpMarket(
    koi price: String = "10450", orderTypes: [OrderType] = [.market, .limit], decimals: Int = 0
) throws -> MarketSnapshot {
    MarketSnapshot(
        language: .en,
        format: AmountFormat(sign: "$", group: ",", decimal: ".", decimals: decimals),
        orderTypes: orderTypes,
        prices: [try symbol("KOI"): try amount(price)],
        total: { quantity, price in
            let product = quantity.value * price.value
            return Amount(product < 0.5 ? 0 : product)
        }
    )
}

func amount(_ text: String) throws -> Amount { try #require(Amount(text)) }

func symbol(_ text: String) throws -> Symbol { try #require(Symbol(rawValue: text)) }

typealias Message = [String: any Sendable]

func message(_ name: String, _ body: Message = [:], version: Int = 1) -> Message {
    ["v": version, "name": name, "body": body]
}

let priceRead = message("price.read", ["symbol": "KOI"])

let firstID = "3f2b8c1e-5d47-4a90-9b6e-0c7d1a2e4f58"
let secondID = "9a1d6f20-73c4-4be8-8f05-52e0b7c3d914"

func orderReview(
    _ id: String = firstID, symbol: String = "KOI", side: String = "buy", quantity: String = "1.5",
    limitPrice: String? = nil
) -> Message {
    var body: Message = ["orderId": id, "symbol": symbol, "side": side, "type": "market", "quantity": quantity]
    if let limitPrice {
        body["type"] = "limit"
        body["limitPrice"] = limitPrice
    }
    return message("order.review", body)
}

func confirmed(_ total: String) throws -> [Action] { [.answer(.confirmed(total: try amount(total)))] }

func refused(_ error: BridgeError) -> [Action] { [.answer(.refused(error))] }
