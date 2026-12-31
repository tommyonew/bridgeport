import Foundation
import Testing

@Test func onlyTheContractAndFoundationAreImported() throws {
    let module = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appending(path: "Sources/BridgeHost")
    let files = try FileManager.default.subpathsOfDirectory(atPath: module.path).filter { $0.hasSuffix(".swift") }
    #expect(files.count >= 5)
    for file in files {
        let text = try String(contentsOf: module.appending(path: file), encoding: .utf8)
        for line in text.split(separator: "\n") where line.contains(/\bimport\b/) {
            #expect(["import BridgeContract", "import Foundation"].contains(line), "\(file)")
        }
    }
}
