/// How long the order form took to open, each time.
public struct OpeningTimes {
    public init() {}

    public var nextIsPrepared: Bool { false }

    public mutating func add(_ time: Duration) {}

    public var summary: String { "" }
}
