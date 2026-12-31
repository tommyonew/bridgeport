import assert from "node:assert/strict";
import { test } from "node:test";
import { readAmount } from "../../bridge/amount.ts";
import { writeRequest, type Order } from "../../bridge/request.ts";
import { examples } from "./examples.ts";

const order = { orderId: "3f2b8c1e-5d47-4a90-9b6e-0c7d1a2e4f58", symbol: "KOI", quantity: readAmount("1.5") };
const marketOrder: Order = { ...order, side: "buy", type: "market" };
const limitOrder: Order = { ...order, side: "sell", type: "limit", limitPrice: readAmount("10400.25") };

/** The requests that the valid examples show, typed in by hand. */
const written: Record<string, () => unknown> = {
  "request-order-review-limit": () => writeRequest("order.review", limitOrder),
  "request-order-review-market": () => writeRequest("order.review", marketOrder),
  "request-page-close": () => writeRequest("page.close", {}),
  "request-price-read": () => writeRequest("price.read", { symbol: "KOI" }),
  "request-session-start": () => writeRequest("session.start", { symbol: "KOI" }),
};

test("a request is written as in the example", async (context) => {
  const valid = examples("request").filter((example) => example.error === undefined);
  const files = valid.map((example) => example.file).sort();
  assert.deepEqual(files, Object.keys(written).sort(), "each valid example has its request in this test");
  for (const { file, message } of valid) {
    await context.test(file, () => assert.deepEqual(written[file]?.(), message));
  }
});

test("a request holds no field that the contract does not know", () => {
  const form = { ...marketOrder, limitPrice: readAmount("10400"), note: "from the form" };
  assert.deepEqual(writeRequest("order.review", form), writeRequest("order.review", marketOrder));
  assert.deepEqual(Object.keys(writeRequest("order.review", form).body).sort(), [
    "orderId", "quantity", "side", "symbol", "type",
  ]);
});
