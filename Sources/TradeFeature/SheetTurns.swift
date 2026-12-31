/// UIKit can't close a sheet that is still opening, and can't open one while another is closing. So each step waits for
/// the end of the one before, and then only the last wish counts.
struct SheetTurns<Sheet: Equatable> {
    enum Step: Equatable {
        case open(Sheet), close(Sheet)
    }

    private var wanted: Sheet?
    /// Also while it is still opening or already closing.
    private var onScreen: Sheet?
    private var isMoving = false

    /// Each of these gives the step that UIKit has to take now, if there is one.
    mutating func want(_ sheet: Sheet?) -> Step? {
        wanted = sheet
        return next()
    }

    mutating func isOpen(_ sheet: Sheet) -> Step? {
        guard onScreen == sheet else { return nil }
        isMoving = false
        return next()
    }

    /// The app has closed it, or the person has swiped it down. Then nobody wants it back. UIKit may report both for
    /// one sheet, and the second report must not count for the next one.
    mutating func isGone(_ sheet: Sheet) -> Step? {
        guard onScreen == sheet else { return nil }
        onScreen = nil
        isMoving = false
        if wanted == sheet { wanted = nil }
        return next()
    }

    private mutating func next() -> Step? {
        guard !isMoving, onScreen != wanted else { return nil }
        isMoving = true
        if let onScreen { return .close(onScreen) }
        onScreen = wanted
        return wanted.map(Step.open)
    }
}
