/// UIKit can't close a sheet that is still opening, and can't open one while another is closing. So each step waits for
/// the end of the one before, and then only the last wish counts.
struct SheetTurns<Sheet: Equatable> {
    enum Step: Equatable {
        case open(Sheet), close(Sheet)
    }

    /// Each of these gives the step that UIKit has to take now, if there is one.
    mutating func want(_ sheet: Sheet?) -> Step? {
        nil
    }

    mutating func isOpen(_ sheet: Sheet) -> Step? {
        nil
    }

    /// The app has closed it, or the person has swiped it down. Then nobody wants it back. UIKit may report both for
    /// one sheet, and the second report must not count for the next one.
    mutating func isGone(_ sheet: Sheet) -> Step? {
        nil
    }
}
