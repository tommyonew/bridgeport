import { BridgeError } from "./error.js";
import { openMessage, readFields } from "./fields.js";
import { readCoinPrice,                } from "./values.js";

/** What the app tells the page without being asked. */




export function readEvent(message         )           {
  const { name } = openMessage(message);
  switch (name) {
    case "price.changed": return { name, body: readCoinPrice(readBody(message)) };
    case "app.active": return { name, body: readActive(readBody(message)) };
    default: throw new BridgeError("unknown_message");
  }
}

function readBody(message         )          {
  return readFields(message, "v", "name", "body").body;
}

function readActive(body         )                      {
  const { active } = readFields(body, "active");
  if (typeof active !== "boolean") throw new BridgeError("bad_body");
  return { active };
}
