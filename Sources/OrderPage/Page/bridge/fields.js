import { BridgeError } from "./error.js";



/** Opens a message. The version comes before everything else that is checked. */
export function openMessage(message         )         {
  if (!isObject(message) || message.v !== 1) throw new BridgeError("bad_version");
  return message;
}

/** The fields of an object that holds exactly these, no fewer and no more. */
export function readFields                     (value         , ...names        )                        {
  if (!isObject(value) || !holdsExactly(value, names)) throw new BridgeError("bad_body");
  return value;
}

export function readChoice                       (value         , choices                   )         {
  const choice = choices.find((known) => known === value);
  if (choice === undefined) throw new BridgeError("bad_body");
  return choice;
}

export function readText(value         )         {
  if (typeof value !== "string") throw new BridgeError("bad_body");
  return value;
}

export function isObject(value         )                  {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function holdsExactly                     (fields        , names        )                                  {
  return Object.keys(fields).length === names.length && names.every((name) => Object.hasOwn(fields, name));
}
