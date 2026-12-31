import assert from "node:assert/strict";
import { test } from "node:test";
import { amountText, readAmount, showAmount } from "../../bridge/amount.ts";
import { examples } from "./examples.ts";

test("0.1 and 0.2 are 0.3", () => {
  assert.equal(readAmount("0.1") + readAmount("0.2"), 30_000_000n);
});

test("an amount keeps all its digits", () => {
  assert.equal(readAmount("999999999999.99999999"), 99_999_999_999_999_999_999n);
  for (const text of ["999999999999.99999999", "0.00000001", "0.12345678", "100000000000", "0"]) {
    assert.equal(amountText(readAmount(text)), text);
  }
});

test("an amount is written in its shortest form", () => {
  assert.equal(amountText(readAmount("1.50")), "1.5");
  assert.equal(amountText(readAmount("0.00")), "0");
});

test("shows an amount as in the examples", async (context) => {
  const valid = examples("amount").filter((example) => example.error === undefined);
  assert.equal(valid.length >= 10, true);
  for (const { file, amount, format, text } of valid) {
    await context.test(file, () => {
      assert.equal(format && showAmount(readAmount(amount), format), text);
    });
  }
});

test("shows the signs of a format as they are", () => {
  const format = { sign: "$1", group: "$&", decimal: "$", decimals: 1 };
  assert.equal(showAmount(readAmount("1000000"), format), "$11$&000$&000$0");
});
