import BridgeContract
import Foundation
import Testing

@testable import BridgeHost

/// When this fails, the message holds the seed. The same seed gives the same steps again.
@Test func randomMessagesNeverPlaceAnOrderWithoutAConfirmation() throws {
    var (orders, repeated, changed, worthNothing, lateTaps, closedSheets) = (0, 0, 0, 0, 0, 0)
    for seed in UInt64(0)..<500 {
        var walk = try RandomWalk(seed: seed)
        if let problem = try walk.firstProblem(steps: 100) {
            Issue.record("seed \(seed), \(problem)")
            return
        }
        orders += walk.confirmed.count
        repeated += walk.repeatedOrders
        changed += walk.changedOrders
        worthNothing += walk.ordersForNothing
        lateTaps += walk.lateTaps
        closedSheets += walk.closedSheets
    }
    // Otherwise a bridge that refuses everything would pass.
    #expect(orders > 1000)
    #expect(repeated > 100)
    #expect(changed > 100)
    #expect(worthNothing > 100)
    #expect(lateTaps > 1000)
    #expect(closedSheets > 500)
}

/// A page that sends anything, and a person who taps on what is on the screen. The record of what the person confirmed
/// is written down from the screen, before the bridge hears of the tap.
private struct RandomWalk {
    private var numbers: SeededNumbers
    private var page: OpenPage
    private var price = "10450"
    private var time = Duration.zero
    private var isOpen = true
    private var oldVisits: [Visit] = []
    private var sheet: Review?
    private var oldSheets: [Review] = []
    private(set) var confirmed: [Review] = []
    private(set) var repeatedOrders = 0
    private(set) var changedOrders = 0
    private(set) var ordersForNothing = 0
    private(set) var lateTaps = 0
    private(set) var closedSheets = 0

    init(seed: UInt64) throws {
        numbers = SeededNumbers(state: seed)
        page = try OpenPage()
    }

    mutating func firstProblem(steps: Int) throws -> String? {
        for step in 1...steps {
            time += .seconds(Int.random(in: 0...20, using: &numbers))
            if let problem = try oneStep() ?? problemWithTheOrders() { return "step \(step): \(problem)" }
        }
        return nil
    }

    private mutating func oneStep() throws -> String? {
        if !isOpen, Bool.random(using: &numbers) { return show(page.host.startVisit()) }
        switch Int.random(in: 0..<100, using: &numbers) {
        case ..<45: return sendMessage()
        case ..<65: return tapOnTheSheet()
        case ..<75: return tapOnAnOldSheet()
        case ..<83: return show(page.host.startVisit()) ?? (isOpen ? nil : "no new visit")
        case ..<85: return leave()
        case ..<89: return show(page.host.webProcessEnded(in: anyVisit(), at: time))
        case ..<91: return show(page.host.timeToStartIsOver(in: anyVisit()))
        default:
            price = pick(["10450", "10475", "9999", "1", "250000"])
            page.market = try madeUpMarket(koi: price)
            return nil
        }
    }

    private func problemWithTheOrders() -> String? {
        let orders = page.host.orders
        if Set(confirmed.map(\.order.id)).count != confirmed.count { return "an order was confirmed twice" }
        if Set(orders.values) != Set(confirmed) || orders.count != confirmed.count {
            return "the orders aren't those that the person confirmed"
        }
        return orders.allSatisfy { $0 == $1.order.id } ? nil : "an order stands under another number"
    }
}

/// What the app shows, and what the person does.
extension RandomWalk {
    /// Does what the bridge says, as far as the person can see it.
    private mutating func show(_ actions: [Action]) -> String? {
        for action in actions {
            switch action {
            case .answer: continue
            case .openSheet(let review):
                if sheet != nil { return "a sheet over a sheet" }
                sheet = review
            case .closeSheet:
                if sheet == nil { return "closes a sheet that isn't there" }
                closedSheets += 1
                putSheetAway()
            case .startVisit(let visit):
                oldVisits.append(page.visit)
                page.visit = visit
                isOpen = true
                if sheet != nil { return "a sheet outlives its page" }
            case .endVisit:
                isOpen = false
                if sheet != nil { return "a sheet outlives its page" }
            }
        }
        return nil
    }

    private mutating func putSheetAway() {
        if let sheet { oldSheets.append(sheet) }
        sheet = nil
    }

    private mutating func leave() -> String? {
        if let problem = show(page.host.endVisit()) { return problem }
        isOpen = false
        return sheet == nil ? nil : "a sheet outlives its page"
    }

    private mutating func tapOnTheSheet() -> String? {
        guard let review = sheet else { return nil }
        putSheetAway()
        if pick([true, true, false]) {
            confirmed.append(review)
            let actions = page.host.confirm(review)
            return actions == [.answer(.confirmed(total: review.total))] ? nil : "a tap on “Confirm” gave \(actions)"
        }
        let actions = page.host.cancel(review)
        return actions == [.answer(.cancelled)] ? nil : "a tap on “Cancel” gave \(actions)"
    }

    private mutating func tapOnAnOldSheet() -> String? {
        guard let review = oldSheets.randomElement(using: &numbers) else { return nil }
        lateTaps += 1
        let actions = Bool.random(using: &numbers) ? page.host.confirm(review) : page.host.cancel(review)
        return actions.isEmpty ? nil : "a tap on an old sheet gave \(actions)"
    }
}

/// What the page sends.
extension RandomWalk {
    private mutating func sendMessage() -> String? {
        let message = randomMessage()
        let frame = Sender(scheme: "bridge-page", host: "order", port: 0, isMainFrame: false)
        let stranger = Sender(scheme: "https", host: "example.com", port: 0, isMainFrame: true)
        let sender = pick(mostly: .page, [frame, stranger], oneIn: 10)
        let visit = anyVisit()
        let actions = page.host.receive(message, from: sender, in: visit, market: page.market)
        if sender != .page { return actions == refused(.notAllowed) ? nil : "a stranger got \(actions)" }
        if visit != page.visit || !isOpen { return actions.isEmpty ? nil : "an old visit got \(actions)" }
        return problem(with: actions, after: SentOrder(message)) ?? show(actions)
    }

    /// Compares with what the test itself has sent, with its own price and with its own record.
    private mutating func problem(with actions: [Action], after sent: SentOrder?) -> String? {
        if let sent, let placed = confirmed.first(where: { $0.order.id == sent.id }) {
            if sent.isShown(on: placed) {
                repeatedOrders += 1
                return actions == [.answer(.confirmed(total: placed.total))] ? nil : "a repeated order got \(actions)"
            }
            changedOrders += 1
            return actions == refused(.badBody) ? nil : "another order under a confirmed number got \(actions)"
        }
        if let sent, sent.total(at: price) == 0 {
            ordersForNothing += 1
            return actions == refused(.badBody) ? nil : "an order for nothing got \(actions)"
        }
        for action in actions {
            if case .answer(.confirmed) = action { return "“confirmed” for an order that nobody confirmed" }
            guard case .openSheet(let review) = action else { continue }
            guard let sent, sent.isShown(on: review), review.price == sent.limitPrice ?? Amount(price),
                review.total.value == sent.total(at: price)
            else { return "the sheet shows \(review) after \(String(describing: sent))" }
        }
        return nil
    }

    private mutating func randomMessage() -> Message {
        let ids = [firstID, firstID, firstID.uppercased(), secondID, "no number"] + (0...5).map { "\(manyIDs)\($0)" }
        switch Int.random(in: 0..<20, using: &numbers) {
        case ..<14:
            var order = orderReview(
                pick(ids), symbol: pick(mostly: "KOI", ["NONE"], oneIn: 10),
                side: pick(mostly: "buy", ["sell"], oneIn: 6),
                quantity: pick(mostly: "1.5", ["2", "2", "0.00000001", "0", "999999999999"], oneIn: 3),
                limitPrice: pick(mostly: nil, ["10400", "10400.5", "0"], oneIn: 4))
            order["v"] = pick(mostly: 1, [1.5, true, "1", 2] as [any Sendable], oneIn: 20)
            return order
        case 14: return message("page.close")
        case 15: return message("session.start", ["symbol": "KOI"])
        case 16: return priceRead
        case 17: return message(pick(["order.confirm", "order.placed", ""]), ["orderId": pick(ids)])
        case 18: return message("order.review", ["orderId": pick(ids), "result": "confirmed"])
        default: return [:]
        }
    }

    private mutating func anyVisit() -> Visit {
        pick(mostly: page.visit, oldVisits + [page.visit], oneIn: 8)
    }

    private mutating func pick<Value>(mostly usual: Value, _ others: [Value], oneIn odds: Int) -> Value {
        Int.random(in: 0..<odds, using: &numbers) == 0 ? pick(others) : usual
    }

    private mutating func pick<Value>(_ values: [Value]) -> Value {
        values[Int.random(in: values.indices, using: &numbers)]
    }
}

private let manyIDs = "0b7e4c52-18d9-4f36-a1c4-6f9e2d8b3a7"

/// An order that the page has sent, read by the test itself. Nil when no order can come of it.
private struct SentOrder {
    let id: OrderID
    let side: String
    let quantity: Amount
    let limitPrice: Amount?

    init?(_ message: Message) {
        guard message["v"] as? Int == 1, let body = message["body"] as? Message, body["symbol"] as? String == "KOI",
            let id = OrderID(body["orderId"] as? String ?? ""), let side = body["side"] as? String,
            let quantity = Amount(body["quantity"] as? String ?? ""), quantity.value > 0
        else { return nil }
        self.id = id
        self.side = side
        self.quantity = quantity
        limitPrice = (body["limitPrice"] as? String).flatMap { Amount($0) }
        if limitPrice?.value == 0 { return nil }
    }

    func isShown(on review: Review) -> Bool {
        let order = review.order
        return order.id == id && order.symbol.rawValue == "KOI" && order.side.rawValue == side
            && order.quantity == quantity && order.limitPrice == limitPrice
    }

    /// Quantity times price, as in the made-up market.
    func total(at price: String) -> Decimal? {
        guard let price = limitPrice ?? Amount(price) else { return nil }
        let product = quantity.value * price.value
        return product < 0.5 ? 0 : product
    }
}

/// SplitMix64. The numbers of the system can't be repeated.
private struct SeededNumbers: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}
