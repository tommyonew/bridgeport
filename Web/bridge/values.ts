import { readAmount, type Amount } from "./amount.ts";
import { BridgeError } from "./error.ts";
import { readFields, readText } from "./fields.ts";

export const orderTypes = ["market", "limit"] as const;
export type OrderType = (typeof orderTypes)[number];

/** The languages of the texts, by the codes that the browser uses as well. */
export const languages = ["en", "id", "tr"] as const;
export type Language = (typeof languages)[number];

export type CoinPrice = { symbol: string; price: Amount };

export function readCoinPrice(body: unknown): CoinPrice {
  const { symbol, price } = readFields(body, "symbol", "price");
  return { symbol: readSymbol(symbol), price: readAmount(price) };
}

function readSymbol(value: unknown): string {
  const symbol = readText(value);
  if (!/^[A-Z]{2,6}$/.test(symbol)) throw new BridgeError("bad_body");
  return symbol;
}
