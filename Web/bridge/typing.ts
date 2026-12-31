import { parseAmount, type Amount } from "./amount.ts";

/** What a person has typed: an amount, or why it is none. 1.250 is unclear: it is 1250 to some and 1.25 to others. */
export type TypedAmount = { amount: Amount } | { problem: "empty" | "unclear" | "not_an_amount" };

/** A point and a comma both count as the decimal sign, because the keyboard follows the phone and not the page. */
export function readTypedAmount(text: string): TypedAmount {
  if (text === "") return { problem: "empty" };
  if (/^[0-9.,]+$/.test(text) && isUnclear(text)) return { problem: "unclear" };
  const amount = parseAmount(text.replace(",", "."));
  return amount === undefined ? { problem: "not_an_amount" } : { amount };
}

function isUnclear(text: string): boolean {
  const [whole, fraction, ...more] = text.split(/[.,]/);
  // Nobody writes 125 as 0.125, so a zero before the sign makes it clear.
  return more.length > 0 || (fraction?.length === 3 && whole !== "0");
}
