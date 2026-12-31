import { mostDecimals, readAmount,                                } from "./amount.js";
import { BridgeError, errorNames,                } from "./error.js";
import { isObject, openMessage, readChoice, readFields, readText } from "./fields.js";
import { languages, orderTypes, readCoinPrice,                                               } from "./values.js";

/** What the page needs to know before it can show its form. */







/** What the person did on the native sheet. */


/** What the app answers to each request that it accepts. */











/** Reads the answer to the request of this name. */
export function readAnswer                                 (name      , message         )               {
  const { ok } = openMessage(message);
  switch (ok) {
    case true: return { ok, body: readBody[name](readFields(message, "v", "ok", "body").body) };
    case false: return { ok, error: readChoice(readFields(message, "v", "ok", "error").error, errorNames) };
    default: throw new BridgeError("bad_body");
  }
}

const readBody                                                                          = {
  "session.start": readSession,
  "price.read": readCoinPrice,
  "order.review": readReview,
  "page.close": readNothing,
};

function readSession(body         )          {
  const fields = readFields(body, "language", "format", "orderTypes", "price");
  return {
    language: readChoice(fields.language, languages),
    format: readFormat(fields.format),
    orderTypes: readOrderTypes(fields.orderTypes),
    price: readAmount(fields.price),
  };
}

function readFormat(value         )               {
  const { sign, group, decimal, decimals } = readFields(value, "sign", "group", "decimal", "decimals");
  return { sign: readText(sign), group: readText(group), decimal: readText(decimal), decimals: readDecimals(decimals) };
}

/** An amount has at most 8 decimals, so a format can't ask for more. */
function readDecimals(value         )         {
  if (typeof value !== "number" || !Number.isInteger(value) || value < 0 || value > mostDecimals) {
    throw new BridgeError("bad_body");
  }
  return value;
}

function readOrderTypes(value         )              {
  if (!Array.isArray(value) || value.length === 0) throw new BridgeError("bad_body");
  return value.map((type) => readChoice(type, orderTypes));
}

function readReview(body         )         {
  if (isObject(body) && body.result === "confirmed") {
    return { result: body.result, total: readAmount(readFields(body, "result", "total").total) };
  }
  return { result: readChoice(readFields(body, "result").result, ["cancelled"]) };
}

function readNothing(body         )                        {
  readFields(body);
  return {};
}
