import BridgeContract

/// What the app has to do now. A list of them is carried out from first to last.
public enum Action: Hashable, Sendable {
    /// Answers the message that was just received. After `confirm` and `cancel`, the one that opened the sheet.
    case answer(Answer)
    /// Opens the native sheet. The answer to this message comes from `confirm` or `cancel`.
    case openSheet(Review)
    /// Closes the sheet, because its page is gone. Nobody has tapped on it, and no answer will follow. If the reply to
    /// the message that opened it is still held, it is let go.
    case closeSheet
    /// Loads the page, if it isn't loading itself already. Only messages that come from this load belong to this visit.
    case startVisit(Visit)
    /// Takes the page away. From now on its messages are dropped.
    case endVisit(Ending)
}

/// Why a visit ended, because the person sees something else each time.
public enum Ending: Hashable, Sendable {
    /// The page has asked for it. The person is back in the list.
    case closed
    /// The page didn't start in time, or its web process ended twice. The person may try again.
    case failed
}
