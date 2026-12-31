import Foundation
import Testing

@testable import BridgeContract

/// A page can put one list into a message a thousand times. WebKit hands over a single one, so that is a short message.
/// Counting how often it is read shows the work of the app without measuring time.
@Test func aListHeldAThousandTimesIsReadNoMoreOftenThanOneHeldTwentyTimes() {
    func reads(heldTimes: Int) -> Int {
        let list = WatchedList()
        _ = JSON(message(holding: list, times: heldTimes))
        return list.reads
    }
    #expect(reads(heldTimes: 1) > 0)
    #expect(reads(heldTimes: 1000) == reads(heldTimes: 20))
}

@Test func anObjectHeldAThousandTimesIsReadNoMoreOftenThanOneHeldTwentyTimes() {
    func reads(heldTimes: Int) -> Int {
        let object = WatchedObject()
        _ = JSON(message(holding: object, times: heldTimes))
        return object.reads
    }
    #expect(reads(heldTimes: 1) > 0)
    #expect(reads(heldTimes: 1000) == reads(heldTimes: 20))
}

@Test func aLongTextIsNotRead() {
    let long = WatchedText(length: 65)
    #expect(JSON(["body": long]) == .object(["body": .other]))
    #expect(JSON(["body": [long]]) == .object(["body": .list([.other])]))
    #expect(long.reads == 0)
    #expect(JSON(["body": WatchedText(length: 64)]) == .object(["body": .text(String(repeating: "a", count: 64))]))
}

@Test func aLongListIsNotRead() {
    let long = WatchedList(length: 65)
    #expect(JSON(["body": long]) == .object(["body": .other]))
    #expect(long.valuesRead == 0)
    #expect(JSON(["body": WatchedList(length: 64)]) == .object(["body": .list(Array(repeating: .text("end"), count: 64))]))
}

@Test func anObjectWithManyFieldsIsKeptApartInsideAMessage() {
    func fields(_ count: Int) -> [String: Int] { Dictionary(uniqueKeysWithValues: (0..<count).map { ("f\($0)", $0) }) }
    #expect(JSON(["body": fields(65)]) == .object(["body": .other]))
    #expect(JSON(["body": fields(64)]) == .object(["body": .object(fields(64).mapValues { .number($0) })]))
}

private func message(holding value: Any, times: Int) -> [String: Any] {
    Dictionary(uniqueKeysWithValues: (0..<times).map { ("f\($0)", value) })
}

private final class WatchedText: NSString, @unchecked Sendable {
    private var size = 0
    private(set) var reads = 0

    convenience init(length: Int) {
        self.init()
        size = length
    }

    override var length: Int { size }

    override func character(at index: Int) -> unichar {
        reads += 1
        return unichar(UInt8(ascii: "a"))
    }

    override func copy(with zone: NSZone? = nil) -> Any {
        reads += 1
        return String(repeating: "a", count: size) as NSString
    }
}

private final class WatchedList: NSArray, @unchecked Sendable {
    private var size = 1
    private(set) var reads = 0
    private(set) var valuesRead = 0

    convenience init(length: Int) {
        self.init()
        size = length
    }

    override var count: Int {
        reads += 1
        return size
    }

    override func object(at index: Int) -> Any {
        valuesRead += 1
        return "end"
    }

    override func copy(with zone: NSZone? = nil) -> Any {
        reads += 1
        valuesRead += size
        return Array(repeating: "end", count: size) as NSArray
    }
}

private final class WatchedObject: NSDictionary {
    private(set) var reads = 0

    override var count: Int {
        reads += 1
        return 1
    }

    override func object(forKey key: Any) -> Any? { "end" }

    override func keyEnumerator() -> NSEnumerator {
        reads += 1
        return (["next"] as NSArray).objectEnumerator()
    }

    override func copy(with zone: NSZone? = nil) -> Any {
        reads += 1
        return ["next": "end"] as NSDictionary
    }
}
