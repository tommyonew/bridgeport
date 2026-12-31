import { BridgeError } from "./error.js";
import { readText } from "./fields.js";



/** An amount of money or of coins, never below zero, counted in parts of 0.00000001. Only this file makes one. */


/** How this version of the app writes an amount. */








export const mostDecimals = 8;
const wellFormed = /^(0|[1-9][0-9]{0,11})(?:\.([0-9]{1,8}))?$/;

/** Reads the amount of a message. Never a number, because a number may have lost digits already. */
export function readAmount(value         )         {
  const amount = parseAmount(readText(value));
  if (amount === undefined) throw new BridgeError("bad_body");
  return amount;
}

export function parseAmount(text        )                     {
  const [, whole, fraction = ""] = wellFormed.exec(text) ?? [];
  return whole === undefined ? undefined : (BigInt(whole + fraction.padEnd(mostDecimals, "0"))          );
}

/** The amount as it stands in a message. */
export function amountText(amount        )         {
  const { whole, fraction } = digits(amount);
  return fraction === "" ? whole : `${whole}.${fraction}`;
}

/** The amount as a person sees it. The app writes it with the same four values, so both show the same text. */
export function showAmount(amount        , format              )         {
  const { whole, fraction } = digits(amount);
  const shown = fraction.padEnd(format.decimals, "0");
  // A function, because `replace` gives a "$" in a text a meaning of its own.
  const grouped = whole.replace(/\B(?=(...)+$)/g, () => format.group);
  return format.sign + grouped + (shown === "" ? "" : format.decimal + shown);
}

/** The digits before and behind the point, without zeros at the end. */
function digits(amount        )                                      {
  const all = amount.toString().padStart(mostDecimals + 1, "0");
  return { whole: all.slice(0, -mostDecimals), fraction: all.slice(-mostDecimals).replace(/0+$/, "") };
}
