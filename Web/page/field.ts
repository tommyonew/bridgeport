import type { Amount } from "../bridge/index.ts";

/** The number in a field: an amount that the app can take, or why it is none. */
export type Reading =
  | { amount: Amount }
  | { problem: "empty" | "not_an_amount" | "zero" | "too_many_decimals" }
  | { problem: "unclear"; clearWays: string[] };

export type FieldRules = {
  /** The decimal sign of this version of the app, for the advice. */
  decimal: string;
  mostDecimals: number;
};

export function readField(_text: string, _rules: FieldRules): Reading {
  return { problem: "empty" };
}
