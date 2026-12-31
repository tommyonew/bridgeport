import BridgeContract

/// The rules of the bridge. It says what to do and does nothing itself.
public struct BridgeHost: Sendable {
    public init() {}

    public mutating func startVisit() -> [Action] {
        [.startVisit(Visit(number: 1))]
    }

    public mutating func receive(
        _ message: Any, from sender: Sender, in visit: Visit, market: MarketSnapshot
    ) -> [Action] {
        []
    }
}
