import Foundation

/// How long the order form took to open, each time. Every other time, a web view was waiting for it. The apps measure
/// and write this down when a start argument asks for it.
public struct OpeningTimes {
    private var all: [Duration] = []

    public init() {}

    public var nextIsPrepared: Bool { !all.count.isMultiple(of: 2) }

    public mutating func add(_ time: Duration) {
        all.append(time)
    }

    public var summary: String {
        let numbered = all.enumerated()
        let prepared = numbered.filter { !$0.offset.isMultiple(of: 2) }.map(\.element)
        let others = numbered.filter { $0.offset.isMultiple(of: 2) }.map(\.element)
        return describe(prepared, "with a prepared web view") + "\n" + describe(others, "without one")
    }

    private func describe(_ times: [Duration], _ kind: String) -> String {
        let sorted = times.sorted()
        guard let slowest = sorted.last else { return "0 times \(kind)" }
        // The same one twice, if there is one in the middle.
        let median = (sorted[(sorted.count - 1) / 2] + sorted[sorted.count / 2]) / 2
        return """
            \(times.count) times \(kind), in milliseconds:
            median \(milliseconds(median)), slowest \(milliseconds(slowest))
            \(times.map(milliseconds).joined(separator: " "))
            """
    }

    private func milliseconds(_ time: Duration) -> String {
        String(format: "%.0f", time / .milliseconds(1))
    }
}
