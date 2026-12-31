import Foundation

/// What the interface tests and the check on a real iPhone ask for. No other place in the apps reads start arguments.
///
///     -pricesStandStill YES   the prices stay as they are at the start
///     -pageIsMissing YES      there is no order page, so the form doesn't open
///     -timeOpenings 40        opens the form so many times and writes down how long each one took
enum StartArguments {
    static var pricesStandStill: Bool { UserDefaults.standard.bool(forKey: "pricesStandStill") }

    /// Nil stands for the page in the app.
    static var page: URL? {
        UserDefaults.standard.bool(forKey: "pageIsMissing") ? .temporaryDirectory.appending(path: "no-page") : nil
    }

    static var openingsToTime: Int? {
        let count = UserDefaults.standard.integer(forKey: "timeOpenings")
        return count > 0 ? count : nil
    }
}
