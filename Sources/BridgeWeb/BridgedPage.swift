import BridgeHost

/// The page of one screen.
@MainActor
public final class BridgedPage {
    public func confirm(_ review: Review) {}

    public func cancel(_ review: Review) {}

    public func tryAgain() {}

    public func close() {}
}
