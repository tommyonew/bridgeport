/// One load of the page. Only `BridgeHost` makes them, so nobody can invent one.
public struct Visit: Hashable, Sendable {
    let number: Int
}
