import assert from "node:assert/strict";
import { test } from "node:test";
import { readField, type FieldRules } from "../../page/field.ts";

const quantity: FieldRules = { decimal: ",", mostDecimals: 8 };
const priceWithTwoDecimals: FieldRules = { decimal: ",", mostDecimals: 2 };
const priceWithoutDecimals: FieldRules = { decimal: ",", mostDecimals: 0 };

function assertWays(text: string, clearWays: string[], rules = quantity): void {
  assert.deepEqual(readField(text, rules), { problem: "unclear", clearWays }, text);
}

function assertProblem(text: string, problem: string, rules = quantity): void {
  assert.deepEqual(readField(text, rules), { problem }, text);
}

test("a clear number is an amount", () => {
  assert.deepEqual(readField("1,5", quantity), { amount: 1_50000000n });
  assert.deepEqual(readField("1.5", quantity), { amount: 1_50000000n });
  assert.deepEqual(readField("0.125", quantity), { amount: 12_500_000n });
  assert.deepEqual(readField("10450", priceWithoutDecimals), { amount: 10_450_00000000n });
});

test("an unclear number has a clear way for each meaning", () => {
  assertWays("1.250", ["1250", "1,25"]);
  assertWays("1,250", ["1250", "1,25"]);
  assertWays("10.000", ["10000", "10"]);
  assertWays("1.250", ["1250", "1.25"], { decimal: ".", mostDecimals: 8 });
});

test("three digits that are no zeros need a fourth one to be clear", () => {
  assertWays("1.255", ["1255", "1,2550"]);
  assertWays("1.250,125", ["1250,1250"]);
});

test("a number with groups has one meaning", () => {
  assertWays("1.250.000", ["1250000"]);
  assertWays("1.250,50", ["1250,5"]);
  assertWays("1,250,000.75", ["1250000,75"]);
  assertWays("1.250.000,00", ["1250000"]);
});

test("nobody writes four digits in front of a group", () => {
  assertWays("1000.250", ["1000,25"]);
});

test("a way that the page would refuse again is not named", () => {
  assertWays("1.250", ["1250"], priceWithoutDecimals);
  assertWays("1.255", ["1255"], priceWithTwoDecimals);
  assertWays("1.250", ["1250", "1,25"], priceWithTwoDecimals);
  assertWays("00.125", []);
  assertWays("0.000.000", []);
  assertWays("1..5", []);
  assertWays("1.,5", []);
  assertWays("0.1.2", []);
  assertWays("1.250", ["1250"], { decimal: "٫", mostDecimals: 8 });
});

test("an unclear number that is no amount in any meaning says why", () => {
  assertProblem("1.250,50", "too_many_decimals", priceWithoutDecimals);
  assertProblem("1.250,555", "too_many_decimals", priceWithTwoDecimals);
  assertProblem("1000.255", "too_many_decimals", priceWithTwoDecimals);
  assertProblem("999.999.999.999.999", "too_large");
  assertProblem("1000000000000.125", "too_large");
});

test("every named way is an amount in the same field", () => {
  const typed = ["1.250", "1.255", "10.000", "1.250,50", "1.250,125", "1.250.000", "1000.250", "00.125", "1..5"];
  let named = 0;
  for (const rules of [quantity, priceWithTwoDecimals, priceWithoutDecimals]) {
    for (const text of typed) {
      const reading = readField(text, rules);
      const ways = "clearWays" in reading ? reading.clearWays : [];
      for (const way of ways) assert.equal("amount" in readField(way, rules), true, `${text} as ${way}`);
      named += ways.length;
    }
  }
  assert.equal(named > 20, true);
});

test("a price has no more decimals than the app allows", () => {
  assertProblem("10,5", "too_many_decimals", priceWithoutDecimals);
  assertProblem("10,5550", "too_many_decimals", priceWithTwoDecimals);
  assert.deepEqual(readField("10,55", priceWithTwoDecimals), { amount: 10_55000000n });
  assert.deepEqual(readField("10,5000", priceWithTwoDecimals), { amount: 10_50000000n });
  assert.deepEqual(readField("10,0", priceWithoutDecimals), { amount: 10_00000000n });
});

test("a number that no message can hold says why", () => {
  for (const text of ["1,123456789", "0.000000001", "999999999999,123456789", "1,500000000"]) {
    assertProblem(text, "too_many_decimals");
    assertProblem(text, "too_many_decimals", priceWithoutDecimals);
  }
  for (const text of ["1234567890123", "1234567890123,5", "1234567890123,", "1234567890123,123456789", "9".repeat(40)]) {
    assertProblem(text, "too_large");
    assertProblem(text, "too_large", priceWithoutDecimals);
  }
  assert.deepEqual(readField("999999999999,12345678", quantity), { amount: 999_999_999_999_12345678n });
  for (const text of ["0123456789012345", "01,123456789", "1,12345678x", "1234567890123x", "-1234567890123"]) {
    assertProblem(text, "not_an_amount");
  }
});

test("zero, nothing and no number are problems of their own", () => {
  assertProblem("0", "zero");
  assertProblem("0,00", "zero");
  assertProblem("", "empty");
  assertProblem("1,", "not_an_amount");
  assertProblem("abc", "not_an_amount");
});
