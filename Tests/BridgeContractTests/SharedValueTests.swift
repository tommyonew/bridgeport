import Foundation
import Testing

@testable import BridgeContract

/// A page can put one list into a list a thousand times. WebKit hands over a single one, so that is a short message.
/// Counting how often it is read shows the work of the app without measuring time.
@Test func aListHeldAThousandTimesIsReadNoMoreOftenThanOneHeldTwentyTimes() {
    func reads(heldTimes: Int) -> Int {
        let list = WatchedList()
        _ = JSON(Array(repeating: list, count: heldTimes))
        return list.reads
    }
    #expect(reads(heldTimes: 1) > 0)
    #expect(reads(heldTimes: 1000) == reads(heldTimes: 20))
}

@Test func anObjectHeldAThousandTimesIsReadNoMoreOftenThanOneHeldTwentyTimes() {
    func reads(heldTimes: Int) -> Int {
        let object = WatchedObject()
        _ = JSON(Array(repeating: object, count: heldTimes))
        return object.reads
    }
    #expect(reads(heldTimes: 1) > 0)
    #expect(reads(heldTimes: 1000) == reads(heldTimes: 20))
}

private final class WatchedList: NSArray {
    private(set) var reads = 0

    override var count: Int {
        reads += 1
        return 1
    }

    override func object(at index: Int) -> Any { "end" }

    override func copy(with zone: NSZone? = nil) -> Any {
        reads += 1
        return ["end"] as NSArray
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
