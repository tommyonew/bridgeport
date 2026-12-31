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

/// Time and chance come from outside, or a test couldn't repeat what happened. This finds the usual ways to write it. It
/// is a net for mistakes and no proof.
@Test(arguments: ["BridgeContract", "BridgeHost", "Markets"])
func noClockNoTaskAndNoRandomNumber(module: String) throws {
    let sources = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appending(path: "Sources/\(module)")
    let files = try FileManager.default.subpathsOfDirectory(atPath: sources.path).filter { $0.hasSuffix(".swift") }
    #expect(!files.isEmpty)
    for file in files {
        let text = try String(contentsOf: sources.appending(path: file), encoding: .utf8)
        for line in text.split(separator: "\n") {
            let code = line.prefix(upTo: line.firstRange(of: "//")?.lowerBound ?? line.endIndex)
            #expect(!readsAClockOrDrawsByChance(String(code)), "\(file): \(line)")
        }
    }
}

@Test(arguments: [
    "Date()", "Date.now", "clock: () -> Date = Date.init", "ContinuousClock().now", "ProcessInfo.processInfo.systemUptime",
    "Task { }", "await wait()", "UUID()", "Int.random(in: 0...1)", "coins.shuffled()", "coins.shuffle()", "symbol.hashValue",
])
func aClockAndChanceAreFound(code: String) {
    #expect(readsAClockOrDrawsByChance(code))
}

@Test(arguments: ["Int.random(in: 1...6, using: &dice)", "Date(timeIntervalSince1970: 0)", "let update = known", "UUID(uuidString: text)"])
func aSeedAndAFixedTimeAreFine(code: String) {
    #expect(!readsAClockOrDrawsByChance(code))
}

private func readsAClockOrDrawsByChance(_ code: String) -> Bool {
    let time = /Clock\b|\.now\b|\bDate\((?!timeInterval)|\bDate\.init\b|systemUptime|\bTimer\b|\bTask\b|\basync\b|\bawait\b|Dispatch/
    let chance = /\bUUID\(\)|\.random\((?!.*using:)|\.shuffled?\((?!.*using:)|SystemRandom|\bhashValue\b/
    return code.contains(time.wordBoundaryKind(.simple)) || code.contains(chance.wordBoundaryKind(.simple))
}
