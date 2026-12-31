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
}

extension [Action] {
    var visit: Visit? {
        for case .startVisit(let visit) in self { return visit }
        return nil
    }
}

func madeUpMarket(
    koi price: String = "10450", orderTypes: [OrderType] = [.market, .limit], decimals: Int = 0
) throws -> MarketSnapshot {
    MarketSnapshot(
        language: .en,
        format: AmountFormat(sign: "$", group: ",", decimal: ".", decimals: decimals),
        orderTypes: orderTypes,
        prices: [try symbol("KOI"): try amount(price)]
    )
}

func amount(_ text: String) throws -> Amount { try #require(Amount(text)) }

func symbol(_ text: String) throws -> Symbol { try #require(Symbol(rawValue: text)) }

typealias Message = [String: any Sendable]

func message(_ name: String, _ body: Message = [:], version: Int = 1) -> Message {
    ["v": version, "name": name, "body": body]
}

let priceRead = message("price.read", ["symbol": "KOI"])

func refused(_ error: BridgeError) -> [Action] { [.answer(.refused(error))] }
