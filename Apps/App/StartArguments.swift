import Foundation

/// What the interface tests ask for. No other place in the apps reads start arguments.
///
///     -pricesStandStill YES   the prices stay as they are at the start
enum StartArguments {
    static var pricesStandStill: Bool { UserDefaults.standard.bool(forKey: "pricesStandStill") }
}
