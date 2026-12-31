import assert from "node:assert/strict";
import { test } from "node:test";
import { readAmount } from "../../bridge/amount.ts";
import { BridgeError } from "../../bridge/error.ts";
import { Bridge, type Connection } from "../../bridge/index.ts";
import { examples } from "./examples.ts";
import { watch, World } from "./world.ts";

const priceAnswer = { v: 1, ok: true, body: { symbol: "KOI", price: "10450" } };
const priceReply = { ok: true, body: { symbol: "KOI", price: 10_450_00000000n } };
const noAnswer = { ok: false, error: "no_answer" };
const hour = 3_600_000;

function askForReview(bridge: Bridge) {
  return bridge.ask("order.review", {
    orderId: "3f2b8c1e-5d47-4a90-9b6e-0c7d1a2e4f58",
    symbol: "KOI",
    side: "buy",
    type: "market",
    quantity: readAmount("1.5"),
  });
}

function exampleMessage(file: string): unknown {
  const example = examples("event").find((candidate) => candidate.file === file);
  if (example === undefined) throw new Error(`There is no example ${file}.`);
  return example.message;
}

test("a request goes to the app and its answer comes back", async () => {
  const world = new World();
  const reply = watch(world.bridge.ask("price.read", { symbol: "KOI" }));
  assert.deepEqual(world.messages, [{ v: 1, name: "price.read", body: { symbol: "KOI" } }]);
  await world.answer(priceAnswer);
  assert.deepEqual(reply.values, [priceReply]);
});

test("gives up after three seconds", async () => {
  const world = new World();
  const replies = [
    watch(world.bridge.ask("session.start", { symbol: "KOI" })),
    watch(world.bridge.ask("price.read", { symbol: "KOI" })),
    watch(world.bridge.ask("page.close", {})),
  ];
  await world.move(2_999);
  assert.deepEqual(replies.map((reply) => reply.values), [[], [], []]);
  await world.move(1);
  assert.deepEqual(replies.map((reply) => reply.values), [[noAnswer], [noAnswer], [noAnswer]]);
});

test("an answer just before the limit counts", async () => {
  const world = new World();
  const reply = watch(world.bridge.ask("price.read", { symbol: "KOI" }));
  await world.move(2_999);
  await world.answer(priceAnswer);
  await world.move(hour);
  assert.deepEqual(reply.values, [priceReply]);
});

test("waits without a limit for order.review", async () => {
  const world = new World();
  const reply = watch(askForReview(world.bridge));
  await world.move(24 * hour);
  assert.deepEqual(reply.values, []);
  await world.answer({ v: 1, ok: true, body: { result: "confirmed", total: "15675" } });
  assert.deepEqual(reply.values, [{ ok: true, body: { result: "confirmed", total: 15_675_00000000n } }]);
});

test("a refusal says why, and an answer that does not fit is no answer", async () => {
  const answers: [unknown, string][] = [
    [{ v: 1, ok: false, error: "busy" }, "busy"],
    [{ v: 1, ok: false, error: "bad_body" }, "bad_body"],
    [{ v: 1, ok: false, error: "bad_version" }, "bad_version"],
    [{ v: 1, ok: false, error: "too_late" }, "no_answer"],
    [{ v: 2, ok: true, body: { result: "cancelled" } }, "no_answer"],
    [{ v: 1, ok: true, body: { result: "confirmed" } }, "no_answer"],
    [undefined, "no_answer"],
  ];
  for (const [message, error] of answers) {
    const world = new World();
    const reply = watch(askForReview(world.bridge));
    await world.answer(message);
    assert.deepEqual(reply.values, [{ ok: false, error }]);
  }
});

test("a message that never reaches the app is no answer", async () => {
  const world = new World();
  const reply = watch(askForReview(world.bridge));
  await world.fail();
  assert.deepEqual(reply.values, [noAnswer]);

  const send: Connection["send"] = () => { throw new Error("There is no app."); };
  const alone = new Bridge({ send, wait: async () => {}, onEvent: () => {} });
  assert.deepEqual(await askForReview(alone), noAnswer);
});

test("an event that the page knows reaches it", () => {
  const world = new World();
  world.bridge.receive(exampleMessage("event-price-changed"));
  world.bridge.receive(exampleMessage("event-app-active"));
  assert.deepEqual(world.events, [
    { name: "price.changed", body: { symbol: "KOI", price: 10_475_00000000n } },
    { name: "app.active", body: { active: true } },
  ]);
});

test("an unknown event is ignored", () => {
  const world = new World();
  world.bridge.receive(exampleMessage("event-unknown"));
  assert.deepEqual(world.events, []);
  world.bridge.receive(exampleMessage("event-app-active"));
  assert.equal(world.events.length, 1);
});

test("an event that does not fit is an error for the app and never reaches the page", () => {
  const world = new World();
  const noPrice = exampleMessage("event-price-changed-no-price");
  assert.throws(() => world.bridge.receive(noPrice), { name: "BridgeError", reason: "bad_body" });
  const version2 = exampleMessage("event-price-changed-version-2");
  assert.throws(() => world.bridge.receive(version2), { name: "BridgeError", reason: "bad_version" });
  assert.deepEqual(world.events, []);
});

test("an error of the page itself is not hidden", async () => {
  const onEvent = () => { throw new BridgeError("unknown_message"); };
  const answer = { get v() { throw new RangeError("A fault of the page."); } };
  const bridge = new Bridge({ send: async () => answer, wait: () => new Promise(() => {}), onEvent });
  assert.throws(() => bridge.receive(exampleMessage("event-app-active")), { name: "BridgeError" });
  await assert.rejects(bridge.ask("page.close", {}), { name: "RangeError" });
});
