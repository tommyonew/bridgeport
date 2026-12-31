import Foundation
import RegexBuilder
import Testing

/// Rule: a value goes to the page as an argument, never into the text of a script. No event of today holds a quote, so
/// no page could show the difference.
@Suite(.timeLimit(.minutes(1)))
struct ScriptTests {
    @Test func everyScriptIsAFixedText() throws {
        let sources = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Sources/BridgeWeb")
        let paths = try FileManager.default.subpathsOfDirectory(atPath: sources.path).filter { $0.hasSuffix(".swift") }
        let texts = try paths.map { try String(contentsOf: sources.appending(path: $0), encoding: .utf8) }
        #expect(texts.map(scripts).reduce(0, +) == 2)
        for (path, text) in zip(paths, texts) { #expect(hasOnlyFixedScripts(text), "\(path)") }
    }

    @Test(arguments: [
        #"view.callAsyncJavaScript("receive(\(text))", arguments: [:])"#,
        #"view.callAsyncJavaScript("receive(" + text + ")", arguments: [:])"#,
        #"view.callAsyncJavaScript(script, arguments: [:])"#,
        "view.callAsyncJavaScript(\n    \"\"\"\n    receive(\\(text))\n    \"\"\", arguments: [:])",
        ##"view.callAsyncJavaScript(#"receive(\#(text))"#, arguments: [:])"##,
        #"view.evaluateJavaScript("receive()")"#,
        #"WKUserScript(source: "let a = \(text)", injectionTime: .atDocumentEnd)"#,
        "WKUserScript(source: script, injectionTime: .atDocumentEnd)",
    ])
    func aScriptThatIsPutTogetherIsFound(code: String) {
        #expect(!hasOnlyFixedScripts(code))
    }
}

private func scripts(in code: String) -> Int { code.matches(of: /callAsyncJavaScript|WKUserScript/).count }

/// The script has to stand in the call itself, as one text without a value in it.
private func hasOnlyFixedScripts(_ code: String) -> Bool {
    let text = /"""(?:[^\\]|\\[^(])*?"""|"(?:[^"\\\n]|\\[^(])*"/
    let call = /callAsyncJavaScript\(\s*|WKUserScript\(\s*source:\s*/
    let fixed = code.matches(of: Regex { call; text; /\s*,/ })
    return fixed.count == scripts(in: code) && !code.contains("evaluateJavaScript")
}
