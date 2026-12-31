import { readTypedAmount, showAmount, type Amount } from "../bridge/index.ts";

/** The number in a field: an amount that the app can take, or why it is none. */
export type Reading =
  | { amount: Amount }
  | { problem: "empty" | "not_an_amount" | "zero" | "too_many_decimals" | "too_large" }
  | { problem: "unclear"; clearWays: string[] };

export type FieldRules = {
  /** The decimal sign of this version of the app, for the advice. */
  decimal: string;
  mostDecimals: number;
};

export function readField(text: string, rules: FieldRules): Reading {
  const typed = readTypedAmount(text);
  if ("amount" in typed) return withinLimits(typed.amount, rules);
  const { problem } = typed;
  if (problem !== "unclear") return { problem: problem === "empty" ? problem : whyNoAmount(text) };
  // The page must never advise something that it would refuse again.
  const ways = meanings(text, rules.decimal).map((way) => ({ way, reading: readField(way, rules) }));
  const clearWays = ways.filter(({ reading }) => "amount" in reading).map(({ way }) => way);
  return clearWays.length === 0 && ways[0] !== undefined && isBeyondLimits(ways[0].reading)
    ? ways[0].reading : { problem, clearWays };
}

/** A clear way to write it wouldn't help here, so the page says what is wrong with the number itself. */
function isBeyondLimits(reading: Reading): boolean {
  return "problem" in reading && (reading.problem === "too_large" || reading.problem === "too_many_decimals");
}

/** A message holds 12 digits before the decimal sign and 8 behind it. What is longer is still a number to a person. */
function whyNoAmount(text: string): "too_large" | "too_many_decimals" | "not_an_amount" {
  if (/^[1-9]\d{12,}(?:[.,]\d*)?$/.test(text)) return "too_large";
  return /^(?:0|[1-9]\d*)[.,]\d{9,}$/.test(text) ? "too_many_decimals" : "not_an_amount";
}

function withinLimits(amount: Amount, { mostDecimals }: FieldRules): Reading {
  if (amount === 0n) return { problem: "zero" };
  return decimalsOf(amount) > mostDecimals ? { problem: "too_many_decimals" } : { amount };
}

function decimalsOf(amount: Amount): number {
  const [, fraction = ""] = showAmount(amount, { sign: "", group: "", decimal: ".", decimals: 0 }).split(".");
  return fraction.length;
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
