import assert from "node:assert/strict";
import { test } from "node:test";
import { exampleMessage, refusal, World } from "./world.ts";

const second = 1_000;

test("the form starts with what the app allows", async () => {
  const world = await World.open("answer-session-start");
  assert.deepEqual(world.messages, [{ v: 1, name: "session.start", body: { symbol: "KOI" } }]);
  assert.equal(world.screen?.language, "id");
  assert.equal(world.screen?.opening, undefined);
  assert.deepEqual(world.form, {
    symbol: "KOI",
    price: "Rp10.450",
    priceNote: "",
    canReadPrice: false,
    side: "buy",
    type: "market",
    types: ["market", "limit"],
    quantity: { text: "", understood: "", problem: "" },
    isReviewing: false,
    notice: [],
    canBeginNewOrder: false,
  });

  const limitOnly = await World.open("answer-session-start-limit-only");
  assert.equal(limitOnly.screen?.language, "tr");
  assert.equal(limitOnly.form.price, "₺1.250,50");
  assert.equal(limitOnly.form.type, "limit");
  assert.deepEqual(limitOnly.form.types, ["limit"]);
  assert.deepEqual(limitOnly.form.limitPrice, { text: "", understood: "", problem: "" });
});

test("until the app answers, the page says that it opens, in the language of the phone", () => {
  const world = new World(["tr-XX", "en"]);
  void world.page.start();
  assert.equal(world.screen?.language, "tr");
  assert.deepEqual(world.screen?.opening, { text: "Emir formu açılıyor…", canTryAgain: false });
  assert.equal(world.screen?.form, undefined);
});

test("without an answer in three seconds the page says so and tries again", async () => {
  const world = new World();
  void world.page.start();
  await world.move(3 * second - 1);
  assert.deepEqual(world.screen?.opening, { text: "Opening the order form…", canTryAgain: false });
  await world.move(1);
  assert.deepEqual(world.screen?.opening, { text: "The app didn’t answer.", canTryAgain: true });

  void world.page.start("price");
  assert.deepEqual(world.screen?.opening, { text: "Opening the order form…", canTryAgain: false });
  assert.equal(world.focus, "opening");
  assert.equal(world.sent("session.start").length, 2);
  await world.answer(exampleMessage("answer-session-start"));
  assert.equal(world.screen?.form, undefined, "the answer to the first question comes too late");
  await world.answer(exampleMessage("answer-session-start"));
  assert.equal(world.form.price, "Rp10.450");
  assert.equal(world.focus, "price");
});

test("a form that opens at once takes no focus away", async () => {
  const world = await World.open();
  assert.equal(world.form.price, "Rp10.450");
  assert.equal(world.focus, undefined);
});

test("a session that is refused or does not fit opens no form", async () => {
  for (const [answer, text] of [
    [refusal("bad_body"), "The order form didn’t open."],
    [exampleMessage("answer-session-start-no-format"), "The app didn’t answer."],
    [undefined, "The app didn’t answer."],
  ] as const) {
    const world = new World();
    void world.page.start();
    await world.answer(answer);
    assert.deepEqual(world.screen?.opening, { text, canTryAgain: true });
    assert.equal(world.screen?.form, undefined);
  }
});
