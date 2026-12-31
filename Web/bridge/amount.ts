import { BridgeError } from "./error.ts";
import { readText } from "./fields.ts";

declare const unit: unique symbol;

/** An amount of money or of coins, never below zero, counted in parts of 0.00000001. Only this file makes one. */
export type Amount = bigint & { readonly [unit]: "0.00000001" };

/** How this version of the app writes an amount. */
export type AmountFormat = {
  sign: string;
  group: string;
  decimal: string;
  /** The least number of decimals that is shown. More digits are never cut off. */
  decimals: number;
};

export const mostDecimals = 8;
const wellFormed = /^(0|[1-9][0-9]{0,11})(?:\.([0-9]{1,8}))?$/;

/** Reads the amount of a message. Never a number, because a number may have lost digits already. */
export function readAmount(value: unknown): Amount {
  const amount = parseAmount(readText(value));
  if (amount === undefined) throw new BridgeError("bad_body");
  return amount;
}

export function parseAmount(text: string): Amount | undefined {
  const [, whole, fraction = ""] = wellFormed.exec(text) ?? [];
  return whole === undefined ? undefined : (BigInt(whole + fraction.padEnd(mostDecimals, "0")) as Amount);
}

/** The amount as it stands in a message. */
export function amountText(amount: Amount): string {
  const { whole, fraction } = digits(amount);
  return fraction === "" ? whole : `${whole}.${fraction}`;
}

/** The amount as a person sees it. The app writes it with the same four values, so both show the same text. */
export function showAmount(amount: Amount, format: AmountFormat): string {
  const { whole, fraction } = digits(amount);
  const shown = fraction.padEnd(format.decimals, "0");
  // A function, because `replace` gives a "$" in a text a meaning of its own.
  const grouped = whole.replace(/\B(?=(...)+$)/g, () => format.group);
  return format.sign + grouped + (shown === "" ? "" : format.decimal + shown);
}

/** The digits before and behind the point, without zeros at the end. */
function digits(amount: Amount): { whole: string; fraction: string } {
  const all = amount.toString().padStart(mostDecimals + 1, "0");
  return { whole: all.slice(0, -mostDecimals), fraction: all.slice(-mostDecimals).replace(/0+$/, "") };
}
