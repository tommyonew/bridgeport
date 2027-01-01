import Foundation

/// What the interface tests and the check on a real iPhone ask for. No other place in the apps reads start arguments.
///
///     -pricesStandStill YES   the prices stay as they are at the start
///     -pageIsMissing YES      there is no order page, so the form doesn't open
///     -timeOpenings 40        opens the form so many times and writes down how long each one took
///     -reviewAfterTouch 300   sends the order so many milliseconds after a finger has touched the bar with “Back”
///     -chooseRowTwice YES     a tap on a row counts as two quick ones
///     -escapeFromSheet YES    leaves the first sheet with the gesture of VoiceOver
///     -sheetVanishes YES      takes the first sheet away as iOS does during a swipe from the edge, without a word
///     -pageEndsInBackground YES  as if iOS had ended the web process of the page to get its memory
enum StartArguments {
    static var pricesStandStill: Bool { UserDefaults.standard.bool(forKey: "pricesStandStill") }

    /// Nil stands for the page in the app.
    static var page: URL? {
        UserDefaults.standard.bool(forKey: "pageIsMissing") ? .temporaryDirectory.appending(path: "no-page") : nil
    }

    static var openingsToTime: Int? { number("timeOpenings") }
    static var reviewAfterTouch: Int? { number("reviewAfterTouch") }
    static var choosesRowTwice: Bool { UserDefaults.standard.bool(forKey: "chooseRowTwice") }
    static var escapesFromSheet: Bool { UserDefaults.standard.bool(forKey: "escapeFromSheet") }
    static var sheetVanishes: Bool { UserDefaults.standard.bool(forKey: "sheetVanishes") }
    static var pageEndsInBackground: Bool { UserDefaults.standard.bool(forKey: "pageEndsInBackground") }
    /// One of those that need the `RehearsalWindow`.
    static var isRehearsal: Bool {
        reviewAfterTouch != nil || choosesRowTwice || escapesFromSheet || sheetVanishes || pageEndsInBackground
    }

    private static func number(_ name: String) -> Int? {
        let number = UserDefaults.standard.integer(forKey: name)
        return number > 0 ? number : nil
    }
}
