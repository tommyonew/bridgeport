import Foundation

/// The files of a small page that behaves like the order page. They go away with this object.
final class PageFolder {
    let url: URL

    /// - Parameter start: What the page does at the end of its script.
    init(start: String = "await start();") throws {
        url = URL.temporaryDirectory.appending(path: "BridgeWebTests-\(UUID().uuidString)")
        try write(PageFolder.document, to: "index.html")
        try write("a { display: block; height: 40px }", to: "page.css")
        try write(PageFolder.message, to: "bridge/index.js")
        try write(start: start)
    }

    deinit { try? FileManager.default.removeItem(at: url) }

    /// The next page that loads does this at its start.
    func write(start: String) throws { try write(PageFolder.frames + PageFolder.script + start, to: "page/main.js") }

    func write(_ text: String, to path: String) throws {
        let file = url.appending(path: path)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: file)
    }

    /// Without a security policy of its own, so the one of the app has to do.
    private static let document = """
        <!doctype html>
        <meta charset="utf-8">
        <link rel="stylesheet" href="page.css">
        <script type="module" src="page/main.js"></script>
        <script>window.inline = "ran"</script>
        <a id="help" href="https://example.invalid/help">Help</a>
        <a id="window" href="https://example.invalid/window" target="_blank">In a window</a>
        <a id="unsafe" href="http://example.invalid/unsafe">Unsafe</a>
        <a id="mail" href="mailto:nobody@example.invalid">Mail</a>
        <a id="file" href="index.html?symbol=KOI" download>The page as a file</a>
        <a id="last" href="https://example.invalid/last">Last</a>
        <noscript><p></p></noscript>
        """

    private static let message = "export const message = (name, body) => ({ v: 1, name, body });"

    /// WebKit gives no animation frames to a web view that is in no visible window: `document.visibilityState` is
    /// “hidden” there. So the page brings its own. A test can hold them back and let them go one by one.
    private static let frames = """
        window.frame = { isHeld: false, waiting: [] };
        window.requestAnimationFrame = (draw) => frame.isHeld ? frame.waiting.push(draw) : setTimeout(draw);
        frame.next = () => frame.waiting.shift()(performance.now());

        """

    /// Says what became of a question, also when the app lets go of it. The end of a review is noted, because it comes
    /// much later.
    private static let script = """
        import { message } from "../bridge/index.js";
        window.ask = (name, body) => webkit.messageHandlers.bridge.postMessage(message(name, body));
        window.endOf = (name, body) => ask(name, body).catch(() => "let go");
        window.review = (order) => {
          window.outcome = "waiting";
          endOf("order.review", order).then((answer) => { outcome = answer });
        };
        window.events = [];
        window.bridge = { receive: (message) => events.push(message) };
        window.start = async () => {
          window.session = await ask("session.start", { symbol: new URLSearchParams(location.search).get("symbol") });
        };

        """
}
