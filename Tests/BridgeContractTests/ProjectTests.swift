import Foundation
import Testing

@testable import BridgeContract

@Test func everyMessageHasAValidAndAnInvalidExample() throws {
    let examples = try Example.all()
    func expectBoth(_ kind: Example.Kind, of name: String?) {
        let found = examples.filter { $0.kind == kind && $0.of == name }
        #expect(found.contains { $0.error == nil }, "a valid \(kind) \(name ?? "")")
        #expect(found.contains { $0.error != nil }, "an invalid \(kind) \(name ?? "")")
    }
    for name in Request.Name.allCases {
        expectBoth(.request, of: name.rawValue)
        expectBoth(.answer, of: name.rawValue)
    }
    for name in Event.Name.allCases {
        expectBoth(.event, of: name.rawValue)
    }
    expectBoth(.amount, of: nil)
    for error in BridgeError.allCases {
        let refusal = Answer.refused(error).json
        #expect(examples.contains { $0.kind == .answer && $0.message == refusal }, "an answer with \(error.rawValue)")
    }
}

@Test func onlyBridgeWebImportsWebKit() throws {
    let sources = Example.repository.appending(path: "Sources")
    let paths = try FileManager.default.subpathsOfDirectory(atPath: sources.path).filter { $0.hasSuffix(".swift") }
    #expect(paths.count > 10)
    for path in paths where !path.hasPrefix("BridgeWeb/") {
        let text = try String(contentsOf: sources.appending(path: path), encoding: .utf8)
        #expect(!text.contains(/\bimport\b.*\bWebKit\b/), "\(path)")
    }
}
