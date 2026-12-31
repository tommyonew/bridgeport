/** Why a message is refused, in the words of the contract. */
export const errorNames = [
  "not_allowed", "bad_version", "unknown_message", "bad_body", "not_available", "busy",
]         ;



/** A message that doesn't fit the contract. */
export class BridgeError extends Error {
                    name = "BridgeError";
           reason           ;

  constructor(reason           ) {
    super(reason);
    this.reason = reason;
  }
}
