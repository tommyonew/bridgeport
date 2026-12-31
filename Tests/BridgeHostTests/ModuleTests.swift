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

/// Time and chance come from outside, or a test couldn't repeat what happened.
@Test(arguments: ["BridgeContract", "BridgeHost", "Markets"])
func noClockNoTaskAndNoRandomNumber(module: String) throws {
    let sources = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appending(path: "Sources/\(module)")
    let files = try FileManager.default.subpathsOfDirectory(atPath: sources.path).filter { $0.hasSuffix(".swift") }
    #expect(!files.isEmpty)
    let forbidden = /Clock\b|\.now\b|\bDate\(|\bTimer\b|\bTask\b|\basync\b|\bawait\b|Dispatch|\bUUID\(\)|\.random|\.shuffled|SystemRandom/
        .wordBoundaryKind(.simple)
    for file in files {
        let text = try String(contentsOf: sources.appending(path: file), encoding: .utf8)
        for line in text.split(separator: "\n") {
            let code = line.prefix(upTo: line.firstRange(of: "//")?.lowerBound ?? line.endIndex)
            #expect(!code.contains(forbidden), "\(file): \(line)")
        }
    }
}
