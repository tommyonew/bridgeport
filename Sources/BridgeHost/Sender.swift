/// Who sent a message, as the web view reports it.
public struct Sender: Hashable, Sendable {
    /// The only one who may use the bridge. A frame inside our own page has the same address, but isn't the main frame.
    static let page = Sender(scheme: "bridge-page", host: "order", port: 0, isMainFrame: true)

    public let scheme: String
    public let host: String
    public let isMainFrame: Bool

    public init(scheme: String, host: String, port: Int, isMainFrame: Bool) {
        self.scheme = scheme
        self.host = host
        self.isMainFrame = isMainFrame
    }
}
