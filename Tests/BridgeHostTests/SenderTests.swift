import BridgeContract
import Foundation
import Testing

@testable import BridgeHost

private let messages: [Message] = [
    priceRead, message("page.close"), message("session.start", ["symbol": "KOI"]), message("price.read", version: 2),
    message("wallet.read"), message("price.read", ["symbol": "NONE"]), [:],
]

@Test(arguments: [
    ["https", "order"], ["bridge-page", "example.com"], ["bridge-page", ""], ["", "order"], ["", ""],
    ["bridge-page", "order.example.com"], ["Bridge-Page", "order"], ["file", ""], ["about", "blank"],
])
func anotherAddressIsNotAllowed(address: [String]) throws {
    var page = try OpenPage()
    let stranger = Sender(scheme: address[0], host: address[1], port: 0, isMainFrame: true)
    #expect(page.send(priceRead, from: stranger) == refused(.notAllowed))
    #expect(page.send(message("page.close"), from: stranger) == refused(.notAllowed))
    #expect(page.send(priceRead) == [.answer(.price(try symbol("KOI"), try amount("10450")))])
}

@Test func anotherPortIsNotAllowed() throws {
    var page = try OpenPage()
    let stranger = Sender(scheme: "bridge-page", host: "order", port: 8080, isMainFrame: true)
    #expect(page.send(priceRead, from: stranger) == refused(.notAllowed))
    #expect(page.send(message("page.close"), from: stranger) == refused(.notAllowed))
    #expect(page.send(priceRead) == [.answer(.price(try symbol("KOI"), try amount("10450")))])
}

@Test func aFrameOfOurOwnPageIsNotAllowed() throws {
    var page = try OpenPage()
    let frame = Sender(scheme: "bridge-page", host: "order", port: 0, isMainFrame: false)
    #expect(page.send(priceRead, from: frame) == refused(.notAllowed))
    #expect(page.send(message("page.close"), from: frame) == refused(.notAllowed))
    #expect(page.send(priceRead) == [.answer(.price(try symbol("KOI"), try amount("10450")))])
}

/// Whatever is right or wrong with the message, a stranger gets the same answer.
@Test func aStrangerLearnsNothingElse() throws {
    var page = try OpenPage()
    for message in messages {
        for isMainFrame in [true, false] {
            let stranger = Sender(scheme: "https", host: "example.com", port: 0, isMainFrame: isMainFrame)
            #expect(page.send(message, from: stranger) == refused(.notAllowed), "\(message)")
        }
    }
}

@Test func theMessageOfAStrangerIsNotRead() throws {
    var page = try OpenPage()
    let watched = WatchedMessage()
    let frame = Sender(scheme: "bridge-page", host: "order", port: 0, isMainFrame: false)
    #expect(page.send(watched, from: frame) == refused(.notAllowed))
    #expect(watched.reads == 0)
    #expect(page.send(watched) == refused(.badVersion))
    #expect(watched.reads > 0)
}

@Test func thePageGetsItsSession() throws {
    var page = try OpenPage(madeUpMarket(orderTypes: [.limit], decimals: 2))
    let session = Session(
        language: .en, format: AmountFormat(sign: "$", group: ",", decimal: ".", decimals: 2), orderTypes: [.limit],
        price: try amount("10450"))
    #expect(page.send(message("session.start", ["symbol": "KOI"])) == [.answer(.session(session))])
}

@Test func thePageGetsThePriceOfThisMoment() throws {
    var page = try OpenPage()
    #expect(page.send(priceRead) == [.answer(.price(try symbol("KOI"), try amount("10450")))])
    page.market = try madeUpMarket(koi: "10475")
    #expect(page.send(priceRead) == [.answer(.price(try symbol("KOI"), try amount("10475")))])
}

@Test func aMessageThatDoesNotFitGetsTheErrorOfTheContract() throws {
    var page = try OpenPage()
    #expect(page.send("price.read") == refused(.badVersion))
    #expect(page.send(message("wallet.read", version: 2)) == refused(.badVersion))
    #expect(page.send(message("wallet.read")) == refused(.unknownMessage))
    #expect(page.send(message("price.read")) == refused(.badBody))
}

@Test func aCoinThatDoesNotExistIsRefused() throws {
    var page = try OpenPage()
    #expect(page.send(message("price.read", ["symbol": "NONE"])) == refused(.badBody))
    #expect(page.send(message("session.start", ["symbol": "NONE"])) == refused(.badBody))
}

/// Counts how often somebody looks into it.
private final class WatchedMessage: NSDictionary {
    private(set) var reads = 0

    override var count: Int {
        reads += 1
        return 0
    }

    override func object(forKey key: Any) -> Any? {
        reads += 1
        return nil
    }

    override func keyEnumerator() -> NSEnumerator {
        reads += 1
        return NSArray().objectEnumerator()
    }

    override func copy(with zone: NSZone? = nil) -> Any {
        reads += 1
        return NSDictionary()
    }
}
