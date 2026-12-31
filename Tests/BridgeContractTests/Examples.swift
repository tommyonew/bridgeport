import Foundation
import Testing

@testable import BridgeContract

/// One file of `Contract/examples`. `Contract/README.md` explains the fields.
struct Example {
    enum Kind: String {
        case request, answer, event, amount
    }

    let file: String
    let kind: Kind
    let of: String?
    let message: JSON?
    let amount: JSON?
    let format: [String: JSON]?
    let text: String?
    let error: BridgeError?
}

extension Example {
    static let folder = repository.appending(path: "Contract/examples")
    static let repository = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent()

    static func all(_ kind: Kind? = nil) throws -> [Example] {
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        let examples = try files.sorted { $0.path < $1.path }.map(Example.init(reading:))
        return examples.filter { kind == nil || $0.kind == kind }
    }

    init(reading url: URL) throws {
        let content = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let file = url.deletingPathExtension().lastPathComponent
        self.file = file
        let fields = try #require(content as? [String: Any], "\(url.lastPathComponent)")
        let known: Set = ["about", "kind", "of", "message", "amount", "format", "text", "error"]
        try #require(known.isSuperset(of: fields.keys), "\(file) has a field that Contract/README.md doesn't know")
        kind = try #require(Kind(rawValue: fields["kind"] as? String ?? ""), "\(file)")
        of = fields["of"] as? String
        message = fields["message"].map { JSON($0) }
        amount = fields["amount"].map { JSON($0) }
        format = (fields["format"] as? [String: Any])?.mapValues { JSON($0) }
        text = fields["text"] as? String
        error = try (fields["error"] as? String).map { try #require(BridgeError(rawValue: $0), "\(file)") }
    }
}
