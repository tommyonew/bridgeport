import assert from "node:assert/strict";
import { test } from "node:test";
import { exampleMessage, refusal, World } from "./world.ts";

const confirmed = exampleMessage("answer-order-review-confirmed");
const open = { isAsked: false, problem: "" };
const asked = { isAsked: true, problem: "" };
const failed = { isAsked: false, problem: "Aplikasi tidak merespons." };

async function review(world: World, answer: unknown): Promise<void> {
  world.page.type("quantity", "1,5");
  void world.page.review();
  await world.answer(answer);
}

async function withConfirmedOrder(): Promise<World> {
  const world = await World.open();
  await review(world, confirmed);
  return world;
}

test("only a confirmed order offers the way back", async () => {
  const world = await World.open();
  assert.equal(world.form.closing, undefined);
  void world.page.close();
  for (const answer of [exampleMessage("answer-order-review-cancelled"), refusal("bad_body"), undefined]) {
    await review(world, answer);
    assert.equal(world.form.closing, undefined);
    void world.page.close();
  }
  assert.deepEqual(world.sent("page.close"), []);
  await review(world, confirmed);
  assert.deepEqual(world.form.closing, open);
});

test("the way back asks the app once", async () => {
  const world = await withConfirmedOrder();
  void world.page.close();
  void world.page.close();
  assert.deepEqual(world.sent("page.close"), [{}]);
  assert.deepEqual(world.form.closing, asked);
  await world.answer(exampleMessage("answer-page-close"));
  await world.move(3_000);
  void world.page.close();
  assert.deepEqual(world.sent("page.close"), [{}], "the app is taking the page away");
  assert.deepEqual(world.form.closing, asked);
});

test("without an answer in three seconds the way back works again", async () => {
  const world = await withConfirmedOrder();
  void world.page.close();
  await world.move(2_999);
  assert.deepEqual(world.form.closing, asked);
  await world.move(1);
  assert.deepEqual(world.form.closing, failed);
  assert.equal(world.form.notice?.[0], "Pesanan dikonfirmasi.");
  assert.equal(world.focus, undefined);

  void world.page.close();
  assert.deepEqual(world.sent("page.close"), [{}, {}]);
  assert.deepEqual(world.form.closing, asked);
});

test("the way back goes away when the next order begins", async () => {
  const world = await withConfirmedOrder();
  world.page.type("quantity", "2");
  assert.equal(world.form.closing, undefined);
  assert.deepEqual(world.form.notice, []);
  void world.page.close();
  assert.deepEqual(world.sent("page.close"), []);
});

test("a way back that failed too late says nothing about the next order", async () => {
  const world = await withConfirmedOrder();
  void world.page.close();
  world.page.type("quantity", "2");
  void world.page.review();
  await world.answer(confirmed, 1);
  assert.equal(world.sent("order.review").length, 2);
  assert.deepEqual(world.form.closing, open);
  await world.move(3_000);
  assert.deepEqual(world.form.closing, open);
});
