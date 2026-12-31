/// Who sent a message, as the web view reports it. The app never says this about itself, so `page` isn't public.
public struct Sender: Hashable, Sendable {
    /// The only one who may use the bridge. A frame inside our own page has the same address, but isn't the main frame.
    static let page = Sender(scheme: "bridge-page", host: "order", port: 0, isMainFrame: true)

    public let scheme: String
    public let host: String
    /// 0 when the address names none, as in `WKSecurityOrigin`.
    public let port: Int
    public let isMainFrame: Bool

    public init(scheme: String, host: String, port: Int, isMainFrame: Bool) {
        self.scheme = scheme
        self.host = host
        self.port = port
        self.isMainFrame = isMainFrame
    }
}
