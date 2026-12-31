import TradeFeature
import UIKit

/// Opens the order form of the first coin again and again, and measures from the tap until the form is drawn. In the
/// end, the times stand in the log, in a file, and on the screen for the person with the phone.
@MainActor
final class TimedOpenings {
    /// Enough for a web view to get ready, and for the phone to calm down.
    private static let pause = Duration.seconds(2)
    private static let limit = Duration.seconds(10)

    private let trade: TradeApp
    private let screens: UINavigationController
    private let clock = ContinuousClock()
    private var readyAt: ContinuousClock.Instant?

    init(_ trade: TradeApp, _ screens: UINavigationController) {
        self.trade = trade
        self.screens = screens
    }

    func run(_ count: Int) async {
        UIApplication.shared.isIdleTimerDisabled = true
        trade.onFormReady = { self.readyAt = self.clock.now }
        defer { trade.onFormReady = {} }
        var times = OpeningTimes()
        for number in 1...count {
            // Said before the list is shown again, because that is where a web view is prepared.
            trade.preparesViews = times.nextIsPrepared
            screens.popToRootViewController(animated: true)
            try? await Task.sleep(for: TimedOpenings.pause)
            guard let time = await openTheFirstCoin() else { return report("Form \(number) of \(count) didn’t open.") }
            times.add(time)
        }
        report(times.summary)
    }

    /// Takes the same way as a finger. The callback reads the clock, so it doesn’t matter how often this looks.
    private func openTheFirstCoin() async -> Duration? {
        guard let list = screens.topViewController?.view as? UITableView else { return nil }
        readyAt = nil
        let start = clock.now
        list.delegate?.tableView?(list, didSelectRowAt: IndexPath(row: 0, section: 0))
        while readyAt == nil, clock.now - start < TimedOpenings.limit { try? await Task.sleep(for: .milliseconds(50)) }
        return readyAt.map { $0 - start }
    }

    private func report(_ times: String) {
        let phone = "\(UIDevice.current.model), iOS \(UIDevice.current.systemVersion), \(Date.now.formatted(.iso8601))"
        let text = "\(phone)\n\(times)\n"
        NSLog("%@", text)
        let alert = UIAlertController(title: "Opening times", message: text, preferredStyle: .alert)
        do {
            try Data(text.utf8).write(to: .documentsDirectory.appending(path: "opening-times.txt"))
        } catch {
            alert.title = "The file can’t be written: \(error.localizedDescription)"
        }
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        screens.present(alert, animated: true)
    }
}
