import Testing

@testable import BridgeContract

private let rupiah = AmountFormat(sign: "Rp", group: ".", decimal: ",", decimals: 0)
private let lira = AmountFormat(sign: "₺", group: ".", decimal: ",", decimals: 2)

/// The answers that the valid examples show, typed in by hand.
private func answer(in file: String) throws -> Answer? {
    let koi = try #require(Symbol(rawValue: "KOI"))
    func amount(_ text: String) throws -> Amount { try #require(Amount(text)) }
    return switch file {
    case "answer-session-start":
        .session(Session(language: .id, format: rupiah, orderTypes: [.market, .limit], price: try amount("10450")))
    case "answer-session-start-limit-only":
        .session(Session(language: .tr, format: lira, orderTypes: [.limit], price: try amount("1250.5")))
    case "answer-price-read": .price(koi, try amount("10450"))
    case "answer-order-review-confirmed": .confirmed(total: try amount("15675"))
    case "answer-order-review-cancelled": .cancelled
    case "answer-page-close": .closed
    case "answer-refused-not-allowed": .refused(.notAllowed)
    case "answer-refused-bad-version": .refused(.badVersion)
    case "answer-refused-unknown-message": .refused(.unknownMessage)
    case "answer-refused-bad-body": .refused(.badBody)
    case "answer-refused-not-available": .refused(.notAvailable)
    case "answer-refused-busy": .refused(.busy)
    default: nil
    }
}

private func event(in file: String) throws -> Event? {
    let koi = try #require(Symbol(rawValue: "KOI"))
    let price = try #require(Amount("10475"))
    return switch file {
    case "event-price-changed": .priceChanged(koi, price)
    case "event-app-active": .appActive(true)
    default: nil
    }
}

@Test func anAnswerIsWrittenAsInTheExample() throws {
    let valid = try Example.all(.answer).filter { $0.error == nil }
    #expect(valid.count >= 12)
    for example in valid {
        let answer = try #require(try answer(in: example.file), "\(example.file) has no answer in this test yet")
        #expect(answer.json == example.message, "\(example.file)")
    }
}

@Test func anEventIsWrittenAsInTheExample() throws {
    let valid = try Example.all(.event).filter { $0.error == nil }
    #expect(valid.count >= 2)
    for example in valid {
        let event = try #require(try event(in: example.file), "\(example.file) has no event in this test yet")
        #expect(event.json == example.message, "\(example.file)")
    }
}

@Test func whatWebKitTakesReadsTheSameAgain() throws {
    let written = try Example.all().filter { $0.error == nil && ($0.kind == .answer || $0.kind == .event) }
    let messages = written.compactMap(\.message)
    #expect(messages.count >= 14)
    for message in messages {
        #expect(JSON(message.object) == message)
    }
    let rest = JSON.object(["none": .null, "list": .list([.bool(false), .number(0)])])
    #expect(JSON(rest.object) == rest)
}
