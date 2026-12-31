import { readTypedAmount, showAmount, type Amount } from "../bridge/index.ts";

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

export function readField(text: string, rules: FieldRules): Reading {
  const typed = readTypedAmount(text);
  if ("amount" in typed) return withinLimits(typed.amount, rules);
  if (typed.problem !== "unclear") return { problem: typed.problem };
  return { problem: "unclear", clearWays: meanings(text, rules.decimal).filter((way) => isAccepted(way, rules)) };
}

function withinLimits(amount: Amount, { mostDecimals }: FieldRules): Reading {
  if (amount === 0n) return { problem: "zero" };
  return decimalsOf(amount) > mostDecimals ? { problem: "too_many_decimals" } : { amount };
}

function decimalsOf(amount: Amount): number {
  const [, fraction = ""] = showAmount(amount, { sign: "", group: "", decimal: ".", decimals: 0 }).split(".");
  return fraction.length;
}

/** The app must never advise something that it would refuse again. */
function isAccepted(way: string, rules: FieldRules): boolean {
  const typed = readTypedAmount(way);
  return "amount" in typed && "amount" in withinLimits(typed.amount, rules);
}

/** What an unclear text could mean, each meaning written in a clear way: with its signs as groups, or as a decimal. */
function meanings(text: string, decimal: string): string[] {
  const [, groups, , rest = ""] = /^(\d{1,3}([.,])\d{3}(?:\2\d{3})*)(?:(?!\2)[.,](\d+))?$/.exec(text) ?? [];
  const [, whole, fraction = ""] = /^(\d+)[.,](\d{3})$/.exec(text) ?? [];
  const ways: string[] = [];
  if (groups !== undefined) ways.push(write(groups.replace(/[.,]/g, ""), rest, decimal));
  if (whole !== undefined) ways.push(write(whole, fraction, decimal));
  return ways;
}

function write(whole: string, fraction: string, decimal: string): string {
  const digits = fraction.replace(/0+$/, "");
  if (digits === "") return whole;
  // Exactly three digits behind the sign would be unclear again, so a zero follows them.
  return whole + decimal + (digits.length === 3 ? `${digits}0` : digits);
}
