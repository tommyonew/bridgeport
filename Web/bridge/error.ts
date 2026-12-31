/** Why a message is refused, in the words of the contract. */
export const errorNames = [
  "not_allowed", "bad_version", "unknown_message", "bad_body", "not_available", "busy",
] as const;

export type ErrorName = (typeof errorNames)[number];

/** A message that doesn't fit the contract. */
export class BridgeError extends Error {
  override readonly name = "BridgeError";
  readonly reason: ErrorName;

  constructor(reason: ErrorName) {
    super(reason);
    this.reason = reason;
  }
}
