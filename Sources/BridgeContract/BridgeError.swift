/// Why a message was refused. The raw values stand in the messages.
public enum BridgeError: String, Error, CaseIterable, Sendable {
    case notAllowed = "not_allowed"
    case badVersion = "bad_version"
    case unknownMessage = "unknown_message"
    case badBody = "bad_body"
    case notAvailable = "not_available"
    case busy
}
