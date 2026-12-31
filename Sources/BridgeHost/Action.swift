import BridgeContract

/// What the app has to do now. A list of them is carried out from first to last.
public enum Action: Hashable, Sendable {
    /// Answers the message that was just received.
    case answer(Answer)
    /// Loads the page. A message belongs to this visit as soon as it comes from this load.
    case startVisit(Visit)
}
