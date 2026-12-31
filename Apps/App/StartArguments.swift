import Foundation

/// What the interface tests ask for. No other place in the apps reads start arguments.
///
///     -pricesStandStill YES   the prices stay as they are at the start
///     -pageIsMissing YES      there is no order page, so the form doesn't open
enum StartArguments {
    static var pricesStandStill: Bool { UserDefaults.standard.bool(forKey: "pricesStandStill") }

    /// Nil stands for the page in the app.
    static var page: URL? {
        UserDefaults.standard.bool(forKey: "pageIsMissing") ? .temporaryDirectory.appending(path: "no-page") : nil
    }
}
