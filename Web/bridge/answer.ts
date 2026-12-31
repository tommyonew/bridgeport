import { mostDecimals, readAmount, type Amount, type AmountFormat } from "./amount.ts";
import { BridgeError, errorNames, type ErrorName } from "./error.ts";
import { isObject, openMessage, readChoice, readFields, readText } from "./fields.ts";
import { languages, orderTypes, readCoinPrice, type CoinPrice, type Language, type OrderType } from "./values.ts";

/** What the page needs to know before it can show its form. */
export type Session = {
  language: Language;
  format: AmountFormat;
  orderTypes: OrderType[];
  price: Amount;
};

/** What the person did on the native sheet. */
export type Review = { result: "confirmed"; total: Amount } | { result: "cancelled" };

/** What the app answers to each request that it accepts. */
export type AnswerBodies = {
  "session.start": Session;
  "price.read": CoinPrice;
  "order.review": Review;
  "page.close": Record<string, never>;
};

export type Answer<Name extends keyof AnswerBodies> =
  | { ok: true; body: AnswerBodies[Name] }
  | { ok: false; error: ErrorName };

/** Reads the answer to the request of this name. */
export function readAnswer<Name extends keyof AnswerBodies>(name: Name, message: unknown): Answer<Name> {
  const { ok } = openMessage(message);
  switch (ok) {
    case true: return { ok, body: readBody[name](readFields(message, "v", "ok", "body").body) };
    case false: return { ok, error: readChoice(readFields(message, "v", "ok", "error").error, errorNames) };
    default: throw new BridgeError("bad_body");
  }
}

const readBody: { [Name in keyof AnswerBodies]: (body: unknown) => AnswerBodies[Name] } = {
  "session.start": readSession,
  "price.read": readCoinPrice,
  "order.review": readReview,
  "page.close": readNothing,
};

function readSession(body: unknown): Session {
  const fields = readFields(body, "language", "format", "orderTypes", "price");
  return {
    language: readChoice(fields.language, languages),
    format: readFormat(fields.format),
    orderTypes: readOrderTypes(fields.orderTypes),
    price: readAmount(fields.price),
  };
}

function readFormat(value: unknown): AmountFormat {
  const { sign, group, decimal, decimals } = readFields(value, "sign", "group", "decimal", "decimals");
  return { sign: readText(sign), group: readText(group), decimal: readText(decimal), decimals: readDecimals(decimals) };
}

/** An amount has at most 8 decimals, so a format can't ask for more. */
function readDecimals(value: unknown): number {
  if (typeof value !== "number" || !Number.isInteger(value) || value < 0 || value > mostDecimals) {
    throw new BridgeError("bad_body");
  }
  return value;
}

function readOrderTypes(value: unknown): OrderType[] {
  if (!Array.isArray(value) || value.length === 0) throw new BridgeError("bad_body");
  return value.map((type) => readChoice(type, orderTypes));
}

function readReview(body: unknown): Review {
  if (isObject(body) && body.result === "confirmed") {
    return { result: body.result, total: readAmount(readFields(body, "result", "total").total) };
  }
  return { result: readChoice(readFields(body, "result").result, ["cancelled"]) };
}

function readNothing(body: unknown): Record<string, never> {
  readFields(body);
  return {};
}
