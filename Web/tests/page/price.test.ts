import assert from "node:assert/strict";
import { test } from "node:test";
import { exampleMessage, refusal, World } from "./world.ts";

const paused = { v: 1, name: "app.active", body: { active: false } };
const active = exampleMessage("event-app-active");

function price(symbol: string, amount: string): unknown {
  return { v: 1, name: "price.changed", body: { symbol, price: amount } };
}

function assertPrice(world: World, shown: string, note: string, canReadPrice = false): void {
  const { price, priceNote } = world.form;
  assert.deepEqual({ price, priceNote, can: world.form.canReadPrice }, { price: shown, priceNote: note, can: canReadPrice });
}

test("the price follows the app", async () => {
  const world = await World.open();
  assertPrice(world, "Rp10.450", "");
  world.page.receive(exampleMessage("event-price-changed"));
  assertPrice(world, "Rp10.475", "");
});

test("a price of another coin is not shown", async () => {
  const world = await World.open();
  world.page.receive(price("SPOON", "4975"));
  assertPrice(world, "Rp10.450", "");
  world.page.receive(price("KOI", "10500"));
  assertPrice(world, "Rp10.500", "");
});

test("the price pauses with the app", async () => {
  const world = await World.open();
  world.page.type("quantity", "1,5");
  world.page.receive(paused);
  assertPrice(world, "Rp10.450", "Harga sedang dijeda.");
  world.page.type("quantity", "2,5");
  assertPrice(world, "Rp10.450", "Harga sedang dijeda.");

  world.page.receive(active);
  assertPrice(world, "Rp10.450", "");
  assert.deepEqual(world.sent("price.read"), [{ symbol: "KOI" }]);
  await world.answer({ v: 1, ok: true, body: { symbol: "KOI", price: "10600" } });
  assertPrice(world, "Rp10.600", "");
  assert.equal(world.form.quantity?.text, "2,5");
  assert.equal(world.focus, undefined);
});

test("a last price during the pause does not end it", async () => {
  const world = await World.open();
  world.page.receive(paused);
  world.page.receive(price("KOI", "10500"));
  assertPrice(world, "Rp10.500", "Harga sedang dijeda.");
});

test("a form that opens while the app is paused says so", async () => {
  const world = new World();
  void world.page.start();
  world.page.receive(paused);
  await world.answer(exampleMessage("answer-session-start"));
  assertPrice(world, "Rp10.450", "Harga sedang dijeda.");
});

test("a price that does not come in three seconds can be asked for again", async () => {
  const world = await World.open();
  world.page.receive(active);
  await world.move(2_999);
  assertPrice(world, "Rp10.450", "");
  await world.move(1);
  assertPrice(world, "Rp10.450", "Harga gagal diperbarui.", true);

  void world.page.readPrice("price");
  assertPrice(world, "Rp10.450", "");
  assert.equal(world.focus, "price");
  assert.equal(world.sent("price.read").length, 2);
  await world.move(3_000);
  assertPrice(world, "Rp10.450", "Harga gagal diperbarui.", true);
  world.page.receive(price("KOI", "10500"));
  assertPrice(world, "Rp10.500", "");
});

test("an answer without the price of this coin is no price", async () => {
  const answers = [
    { v: 1, ok: true, body: { symbol: "SPOON", price: "4975" } },
    refusal("bad_body"),
    exampleMessage("answer-price-read-price-is-a-number"),
  ];
  for (const answer of answers) {
    const world = await World.open();
    world.page.receive(active);
    await world.answer(answer);
    assertPrice(world, "Rp10.450", "Harga gagal diperbarui.", true);
  }
});

test("a price that came in the meantime counts more than the answer or its absence", async () => {
  const world = await World.open();
  world.page.receive(active);
  world.page.receive(price("KOI", "10500"));
  await world.answer({ v: 1, ok: true, body: { symbol: "KOI", price: "10400" } });
  assertPrice(world, "Rp10.500", "");
  await world.move(3_000);
  assertPrice(world, "Rp10.500", "");
});

test("of two questions for the price only the newer one counts", async () => {
  const answer = (amount: string) => ({ v: 1, ok: true, body: { symbol: "KOI", price: amount } });
  const world = await World.open();
  world.page.receive(active);
  world.page.receive(active);
  await world.answer(answer("10600"), 1);
  await world.answer(answer("10400"));
  assertPrice(world, "Rp10.600", "");

  world.page.receive(active);
  await world.move(2_000);
  world.page.receive(active);
  await world.move(1_000);
  assertPrice(world, "Rp10.600", "", false);
  await world.move(2_000);
  assertPrice(world, "Rp10.600", "Harga gagal diperbarui.", true);
});

test("a pause makes an open question for the price worthless", async () => {
  const world = await World.open();
  world.page.receive(active);
  world.page.receive(paused);
  await world.move(3_000);
  assertPrice(world, "Rp10.450", "Harga sedang dijeda.");
});

test("an event before the form is open changes nothing but the pause", async () => {
  const world = new World();
  void world.page.start();
  world.page.receive(active);
  world.page.receive(price("KOI", "10500"));
  assert.equal(world.messages.length, 1);
  await world.answer(exampleMessage("answer-session-start"));
  assertPrice(world, "Rp10.450", "");
});
