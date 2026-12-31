import assert from "node:assert/strict";
import { test } from "node:test";
import { readTypedAmount } from "../../bridge/typing.ts";

/** The expected amounts are counted in parts of 0.00000001. */
function assertAmount(text: string, amount: bigint): void {
  assert.deepEqual(readTypedAmount(text), { amount }, text);
}

function assertProblem(text: string, problem: string): void {
  assert.deepEqual(readTypedAmount(text), { problem }, JSON.stringify(text));
}

test("1.250 is refused and 0.125 is not", () => {
  assertProblem("1.250", "unclear");
  assertProblem("1,250", "unclear");
  assertProblem("10.000", "unclear");
  assertProblem("999999999999.125", "unclear");
  assertAmount("0.125", 12_500_000n);
  assertAmount("0,125", 12_500_000n);
});

test("two signs are refused", () => {
  for (const text of ["1.250.000", "1.250,50", "1,250.50", "1,250,000", "1..5", "1.,5", "0.1.2"]) {
    assertProblem(text, "unclear");
  }
});

test("a point and a comma both count as the decimal sign", () => {
  assertAmount("1250", 1_250_00000000n);
  assertAmount("1.25", 1_25000000n);
  assertAmount("1,25", 1_25000000n);
  assertAmount("1,2", 1_20000000n);
  assertAmount("1.2500", 1_25000000n);
  assertAmount("0", 0n);
  assertAmount("999999999999,99999999", 999_999_999_999_99999999n);
});

test("an empty field is not called wrong", () => {
  assertProblem("", "empty");
});

test("what is no amount is refused and not repaired", () => {
  for (const text of [" ", " 1", "1 ", "1 250", "1\n", "1\u00a0250"]) {
    assertProblem(text, "not_an_amount");
  }
  for (const text of ["-1", "+1", "1e3", "Rp1250", "abc", "1.abc", "1.2.x"]) {
    assertProblem(text, "not_an_amount");
  }
  for (const text of [".", ".5", "5.", ",5", "5,", "01", "00.5"]) {
    assertProblem(text, "not_an_amount");
  }
});

test("digits of other scripts are refused", () => {
  for (const text of ["１２", "١٢", "१२", "1٫5", "1．5"]) {
    assertProblem(text, "not_an_amount");
  }
});

test("too many digits are refused and not cut off", () => {
  for (const text of ["1000000000000", "0.123456789", "0,000000001"]) {
    assertProblem(text, "not_an_amount");
  }
});
