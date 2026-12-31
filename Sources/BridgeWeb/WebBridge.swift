import BridgeContract
import BridgeHost
import Foundation

/// The app's end of the bridge.
@MainActor
public final class WebBridge {
    public init<Time: Clock>(
        folder: URL, market: @escaping @MainActor () -> MarketSnapshot, openOutside: @escaping @MainActor (URL) -> Void,
        clock: Time = ContinuousClock()
    ) where Time.Duration == Duration {}

    public var orders: [OrderID: Review] { [:] }

    public func open(_ symbol: Symbol, on screen: any PageScreen) -> BridgedPage { BridgedPage() }

    public func send(_ event: Event) {}
}
