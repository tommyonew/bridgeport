import assert from "node:assert/strict";
import { test } from "node:test";
import { readAmount } from "../../bridge/amount.ts";
import { readAnswer, type AnswerBodies } from "../../bridge/answer.ts";
import type { ErrorName } from "../../bridge/error.ts";
import { readEvent } from "../../bridge/event.ts";
import { examples, type Example } from "./examples.ts";

const rupiah = { sign: "Rp", group: ".", decimal: ",", decimals: 0 };
const lira = { sign: "₺", group: ".", decimal: ",", decimals: 2 };

/** What the valid examples say, typed in by hand. An amount is counted in parts of 0.00000001. */
const expected: Record<string, unknown> = {
  "amount-below-one": 5_000_000n,
  "amount-four-digits": 1_000_00000000n,
  "amount-lira": 1_250_50000000n,
  "amount-longest": 999_999_999_999_99999999n,
  "amount-more-decimals-than-the-format": 12345678n,
  "amount-no-sign": 1_50000000n,
  "amount-rupiah": 1_250_000_00000000n,
  "amount-smallest": 1n,
  "amount-three-digits": 999_00000000n,
  "amount-zero": 0n,
  "answer-order-review-cancelled": { ok: true, body: { result: "cancelled" } },
  "answer-order-review-confirmed": { ok: true, body: { result: "confirmed", total: 15_675_00000000n } },
  "answer-page-close": { ok: true, body: {} },
  "answer-price-read": { ok: true, body: { symbol: "KOI", price: 10_450_00000000n } },
  "answer-refused-bad-body": { ok: false, error: "bad_body" },
  "answer-refused-bad-version": { ok: false, error: "bad_version" },
  "answer-refused-busy": { ok: false, error: "busy" },
  "answer-refused-not-allowed": { ok: false, error: "not_allowed" },
  "answer-refused-not-available": { ok: false, error: "not_available" },
  "answer-refused-unknown-message": { ok: false, error: "unknown_message" },
  "answer-session-start": {
    ok: true,
    body: { language: "id", format: rupiah, orderTypes: ["market", "limit"], price: 10_450_00000000n },
  },
  "answer-session-start-limit-only": {
    ok: true,
    body: { language: "tr", format: lira, orderTypes: ["limit"], price: 1_250_50000000n },
  },
  "event-app-active": { name: "app.active", body: { active: true } },
  "event-price-changed": { name: "price.changed", body: { symbol: "KOI", price: 10_475_00000000n } },
};

function read({ kind, of, message, amount }: Example): unknown {
  switch (kind) {
    case "answer": return readAnswer(of as keyof AnswerBodies, message);
    case "event": return readEvent(message);
    case "amount": return readAmount(amount);
    case "request": throw new Error("The page writes requests and doesn't read them.");
  }
}

function assertRefused(run: () => unknown, reason: ErrorName | string, about: string): void {
  assert.throws(run, { name: "BridgeError", reason }, about);
}

test("every example gives the result it names", async (context) => {
  const all = [...examples("amount"), ...examples("answer"), ...examples("event")];
  const valid = all.filter((example) => example.error === undefined).map((example) => example.file);
  assert.deepEqual(valid.sort(), Object.keys(expected).sort(), "each valid example has its result in this test");
  for (const example of all) {
    await context.test(example.file, () => {
      if (example.error === undefined) {
        assert.deepEqual(read(example), expected[example.file]);
      } else {
        assertRefused(() => read(example), example.error, example.file);
      }
    });
  }
});

test("an answer that does not fit is an error, not a guess", () => {
  const price = { symbol: "KOI", price: "10450" };
  const notFitting: [unknown, ErrorName][] = [
    [undefined, "bad_version"],
    [null, "bad_version"],
    ["ok", "bad_version"],
    [[1, true, price], "bad_version"],
    [{ ok: true, body: price }, "bad_version"],
    [{ v: "1", ok: true, body: price }, "bad_version"],
    [{ v: true, ok: true, body: price }, "bad_version"],
    [{ v: 1.0000000000000002, ok: true, body: price }, "bad_version"],
    [{ v: 2, ok: "yes", body: 5 }, "bad_version"],
    [{ v: 1, ok: "true", body: price }, "bad_body"],
    [{ v: 1, ok: 1, body: price }, "bad_body"],
    [{ v: 1, ok: true }, "bad_body"],
    [{ v: 1, ok: true, body: null }, "bad_body"],
    [{ v: 1, ok: true, body: ["KOI", "10450"] }, "bad_body"],
    [{ v: 1, ok: true, body: price, time: 12 }, "bad_body"],
    [{ v: 1, ok: true, body: { ...price, change: "25" } }, "bad_body"],
    [{ v: 1, ok: true, body: { ...price, symbol: "koi" } }, "bad_body"],
    [{ v: 1, ok: true, body: { ...price, symbol: ["KOI"] } }, "bad_body"],
    [{ v: 1, ok: true, body: { ...price, price: ["10450"] } }, "bad_body"],
    [{ v: 1, ok: true, body: { result: "cancelled" } }, "bad_body"],
    [{ v: 1, ok: false, error: "toString" }, "bad_body"],
    [{ v: 1, ok: false, error: ["busy"] }, "bad_body"],
  ];
  for (const [message, reason] of notFitting) {
    assertRefused(() => readAnswer("price.read", message), reason, JSON.stringify(message));
  }
});

test("a result of a review that the contract does not know is an error", () => {
  for (const body of [{ result: "maybe" }, { result: "maybe", total: "1" }, { total: "1" }, {}, "confirmed"]) {
    const message = { v: 1, ok: true, body };
    assertRefused(() => readAnswer("order.review", message), "bad_body", JSON.stringify(body));
  }
});

test("a session that does not fit is an error", () => {
  const session = { language: "id", format: rupiah, orderTypes: ["market"], price: "10450" };
  const notFitting = [
    { ...session, language: "toString" },
    { ...session, orderTypes: "market" },
    { ...session, orderTypes: { 0: "market", length: 1 } },
    { ...session, orderTypes: ["market", 5] },
    { ...session, format: "Rp" },
    { ...session, format: { ...rupiah, sign: 5 } },
    { ...session, format: { ...rupiah, group: null } },
    { ...session, format: { ...rupiah, decimal: 5 } },
    { ...session, format: { ...rupiah, decimals: 0.5 } },
    { ...session, format: { ...rupiah, decimals: -1 } },
    { ...session, format: { ...rupiah, decimals: 9 } },
    { ...session, format: { ...rupiah, space: " " } },
  ];
  for (const body of notFitting) {
    const message = { v: 1, ok: true, body };
    assertRefused(() => readAnswer("session.start", message), "bad_body", JSON.stringify(body));
  }
});

test("an event is checked in the order version, name, body", () => {
  const notFitting: [unknown, ErrorName][] = [
    [null, "bad_version"],
    [{ v: 1.0000000000000002, name: "app.active", body: { active: true } }, "bad_version"],
    [{ v: 2, name: "news.changed", body: 5 }, "bad_version"],
    [{ v: 1, body: { active: true } }, "unknown_message"],
    [{ v: 1, name: "news.changed", body: 5, time: 12 }, "unknown_message"],
    [{ v: 1, name: "toString", body: {} }, "unknown_message"],
    [{ v: 1, name: ["app.active"], body: { active: true } }, "unknown_message"],
    [{ v: 1, name: "app.active" }, "bad_body"],
    [{ v: 1, name: "app.active", body: { active: 1 } }, "bad_body"],
    [{ v: 1, name: "app.active", body: { active: true }, time: 12 }, "bad_body"],
    [{ v: 1, name: "app.active", body: { active: true, since: 12 } }, "bad_body"],
    [{ v: 1, name: "price.changed", body: { symbol: "K", price: "1" } }, "bad_body"],
  ];
  for (const [message, reason] of notFitting) {
    assertRefused(() => readEvent(message), reason, JSON.stringify(message));
  }
});
