import assert from "node:assert/strict";
import { test } from "node:test";
import { exampleMessage, orderId, refusal, World } from "./world.ts";

const confirmed = exampleMessage("answer-order-review-confirmed");
const cancelled = exampleMessage("answer-order-review-cancelled");
const marketOrder = { orderId: orderId(1), symbol: "KOI", side: "buy", type: "market", quantity: "1.5" };

const notPlaced = ["Dibatalkan. Pesanan ini tidak dibuat."];
const stillOpen = "Masih ada pesanan yang terbuka. Selesaikan dulu.";
const notAvailable = "Jenis pesanan ini tidak tersedia.";
const mayBePlaced = "Pesanan sebelumnya mungkin sudah dibuat.";
const refused = ["Aplikasi tidak menerima pesanan ini. Periksa isian Anda."];
const unanswered = [
  "Tidak ada jawaban yang jelas dari aplikasi, jadi pesanan Anda mungkin sudah dibuat. Periksa lagi tanpa mengubah "
  + "apa pun. Pesanan tidak akan dibuat dua kali.",
];
const onlyIfAnother = "Buat pesanan baru hanya jika Anda ingin memesan lagi.";
const refusedInDoubt = ["Aplikasi tidak menerima pesanan ini.", mayBePlaced, onlyIfAnother];

/** An open form with 1,5 in it. */
async function filled(): Promise<World> {
  const world = await World.open();
  world.page.type("quantity", "1,5");
  return world;
}

/** Taps “Review order”. A null stands for an app that never answers. */
async function review(world: World, answer: unknown): Promise<void> {
  void world.page.review();
  await (answer === null ? world.fail() : world.answer(answer));
}

function lastOrderId(world: World): string | undefined {
  return world.sent("order.review").at(-1)?.orderId;
}

test("review sends one message", async () => {
  const world = await filled();
  void world.page.review();
  void world.page.review();
  assert.deepEqual(world.sent("order.review"), [marketOrder]);
  assert.equal(world.form.isReviewing, true);
  await world.move(3_600_000);
  void world.page.review();
  assert.equal(world.messages.length, 2, "a person may take an hour, and is asked only once");

  await world.answer(cancelled);
  assert.equal(world.form.isReviewing, false);
  void world.page.review();
  assert.deepEqual(world.sent("order.review"), [marketOrder, marketOrder]);
});

test("a limit order goes with its price", async () => {
  const world = await World.open("answer-session-start-limit-only");
  world.page.choose({ side: "sell" });
  world.page.type("quantity", "0,125");
  world.page.type("limitPrice", "1250,50");
  void world.page.review();
  assert.deepEqual(world.sent("order.review"), [{
    orderId: orderId(1), symbol: "KOI", side: "sell", type: "limit", quantity: "0.125", limitPrice: "1250.5",
  }]);
});

test("a limit price that was typed and then hidden is not sent", async () => {
  const world = await filled();
  world.page.choose({ type: "limit" });
  world.page.type("limitPrice", "1.250");
  world.page.choose({ type: "market" });
  void world.page.review();
  assert.deepEqual(world.sent("order.review"), [marketOrder]);
});

test("nothing is sent while a field is wrong, and the person is led to the first one", async () => {
  const world = await World.open();
  world.page.choose({ type: "limit" });
  void world.page.review();
  assert.equal(world.focus, "quantity");
  world.page.type("quantity", "1.250");
  void world.page.review();
  assert.equal(world.focus, "quantity");
  world.page.type("quantity", "1250");
  world.page.type("limitPrice", "10,5");
  void world.page.review();
  assert.equal(world.focus, "limitPrice");
  assert.equal(world.form.limitPrice?.problem, "Tulis harga tanpa desimal.");
  assert.equal(world.form.isReviewing, false);
  assert.deepEqual(world.sent("order.review"), []);

  world.page.type("limitPrice", "10");
  void world.page.review();
  assert.equal(world.sent("order.review").length, 1);
});

test("nothing changes under an open review but the price", async () => {
  const world = await filled();
  void world.page.review();
  const before = world.form;
  world.page.type("quantity", "9");
  world.page.choose({ side: "sell" });
  world.page.choose({ type: "limit" });
  world.page.beginNewOrder();
  assert.deepEqual(world.form, before);
  world.page.receive(exampleMessage("event-price-changed"));
  assert.deepEqual(world.form, { ...before, price: "Rp10.475" });

  await world.answer(cancelled);
  assert.deepEqual(world.form.quantity?.text, "1,5");
  assert.equal(world.form.side, "buy");
});

test("a new order number after a confirmed order", async () => {
  const world = await filled();
  world.page.choose({ side: "sell" });
  await review(world, confirmed);
  assert.deepEqual(world.form.notice, ["Pesanan dikonfirmasi.", "Jual: 1,5 KOI", "Total: Rp15.675"]);
  assert.equal(world.focus, "notice");
  assert.equal(world.form.isReviewing, false);
  assert.equal(world.form.canBeginNewOrder, false);
  assert.deepEqual(world.form.quantity, { text: "", understood: "", problem: "" });

  world.page.type("quantity", "2");
  assert.deepEqual(world.form.notice, []);
  void world.page.review();
  const [first, second] = world.sent("order.review");
  assert.equal(first?.orderId, orderId(1));
  assert.equal(second?.orderId === orderId(1), false);
  assert.equal(second?.quantity, "2");
});

test("cancel keeps the form", async () => {
  const world = await filled();
  world.page.choose({ type: "limit" });
  world.page.type("limitPrice", "10500");
  const before = world.form;
  await review(world, cancelled);
  assert.deepEqual(world.form, { ...before, notice: notPlaced });
  assert.equal(world.focus, "notice");
  void world.page.review();
  assert.deepEqual(world.form.notice, []);
  assert.equal(lastOrderId(world), orderId(1));
});

test("every end but a confirmed order keeps the order number and says what happened", async () => {
  const ends: [unknown, string[]][] = [
    [refusal("bad_body"), refused],
    [refusal("not_allowed"), refused],
    [refusal("bad_version"), refused],
    [refusal("not_available"), [notAvailable]],
    [refusal("busy"), [stillOpen]],
    [null, unanswered],
    [undefined, unanswered],
    [exampleMessage("answer-order-review-confirmed-no-total"), unanswered],
  ];
  for (const [answer, notice] of ends) {
    const world = await filled();
    await review(world, answer);
    assert.deepEqual(world.form.notice, notice);
    assert.equal(world.form.quantity?.text, "1,5");
    assert.equal(world.form.isReviewing, false);
    assert.equal(world.form.canBeginNewOrder, false);
    assert.equal(world.focus, "notice");
    void world.page.review();
    assert.deepEqual(world.sent("order.review"), [marketOrder, marketOrder]);
  }
});

test("an order that may be placed already is not called refused", async () => {
  const world = await filled();
  await review(world, null);
  world.page.type("quantity", "2");
  await review(world, refusal("bad_body"));
  assert.deepEqual(world.form.notice, refusedInDoubt);
  assert.equal(world.form.canBeginNewOrder, true);
  assert.equal(world.form.quantity?.text, "2");

  world.page.beginNewOrder();
  assert.deepEqual(world.form.notice, []);
  assert.equal(world.form.canBeginNewOrder, false);
  assert.equal(world.form.quantity?.text, "");
  assert.equal(world.focus, "quantity");
  assert.equal(world.sent("order.review").length, 2, "a new order is not sent by itself");
  world.page.type("quantity", "2");
  await review(world, refusal("bad_body"));
  assert.deepEqual(world.form.notice, refused, "the doubt was about the other order number");
  assert.equal(lastOrderId(world) === orderId(1), false);
});

test("two refusals in a row raise no doubt", async () => {
  const world = await filled();
  await review(world, refusal("bad_body"));
  await review(world, refusal("bad_body"));
  assert.deepEqual(world.form.notice, refused);
  assert.equal(world.form.canBeginNewOrder, false);
});

test("a tap that sends nothing leaves the confirmation where it is", async () => {
  const world = await filled();
  await review(world, confirmed);
  const lines = ["Pesanan dikonfirmasi.", "Beli: 1,5 KOI", "Total: Rp15.675"];
  for (const _ of [1, 2]) {
    void world.page.review();
    assert.deepEqual(world.form.notice, lines);
    assert.deepEqual(world.form.closing, { isAsked: false, problem: "" });
    assert.equal(world.form.quantity?.problem, "Masukkan jumlah.");
    assert.equal(world.focus, "quantity");
  }
  world.page.leave("quantity");
  world.page.receive(exampleMessage("event-price-changed"));
  assert.deepEqual(world.form.notice, lines);
  assert.equal(world.sent("order.review").length, 1);
});

test("the next order takes the confirmation away, with its first number or its first choice", async () => {
  for (const begin of [
    (world: World) => world.page.type("quantity", "2"),
    (world: World) => world.page.choose({ side: "sell" }),
    (world: World) => world.page.choose({ type: "limit" }),
  ]) {
    const world = await filled();
    await review(world, confirmed);
    begin(world);
    assert.deepEqual(world.form.notice, []);
  }
});

test("while an order may be placed, the page keeps saying so", async () => {
  const world = await filled();
  await review(world, null);
  world.page.type("quantity", "");
  assert.deepEqual(world.form.notice, unanswered);
  void world.page.review();
  assert.deepEqual(world.form.notice, unanswered, "a tap that sends nothing");
  world.page.choose({ type: "limit" });
  world.page.choose({ type: "market" });
  world.page.type("quantity", "2");
  void world.page.review();
  assert.equal(world.form.isReviewing, true);
  assert.deepEqual(world.form.notice, unanswered, "under the sheet");

  await world.answer(refusal("bad_body"));
  assert.deepEqual(world.form.notice, refusedInDoubt);
  world.page.type("quantity", "3");
  assert.deepEqual(world.form.notice, [mayBePlaced, onlyIfAnother], "nobody has refused what stands there now");
  assert.equal(world.form.canBeginNewOrder, true);
  void world.page.review();
  assert.deepEqual(world.form.notice, [mayBePlaced], "the app is asking for a confirmation, so it refuses nothing");
  assert.equal(world.form.canBeginNewOrder, false, "nothing begins under the sheet");
  await world.answer(confirmed);
  world.page.type("quantity", "4");
  assert.deepEqual(world.form.notice, [], "a confirmed order is a clear end");
});

test("the doubt stays through answers that say nothing about the first order", async () => {
  for (const [error, reason] of [["busy", stillOpen], ["not_available", notAvailable]] as const) {
    const world = await filled();
    // A confirmed order whose total can't be read looks like this.
    await review(world, exampleMessage("answer-order-review-confirmed-no-total"));
    await review(world, refusal(error));
    assert.deepEqual(world.form.notice, [reason, mayBePlaced]);
    assert.equal(world.form.canBeginNewOrder, false);
    world.page.choose({ side: "sell" });
    assert.deepEqual(world.form.notice, [mayBePlaced], "the reason was about the last try");
    await review(world, refusal("bad_body"));
    assert.deepEqual(world.form.notice, refusedInDoubt);
    assert.equal(world.form.canBeginNewOrder, true);
  }
});

test("in doubt no refusal sounds as if nothing was placed", async () => {
  for (const error of ["bad_body", "not_allowed", "bad_version"]) {
    const world = await filled();
    await review(world, null);
    await review(world, refusal(error));
    assert.deepEqual(world.form.notice, refusedInDoubt, error);
  }
});

test("a second refusal in doubt says the same as the first", async () => {
  const world = await filled();
  await review(world, null);
  await review(world, refusal("bad_body"));
  void world.page.review();
  assert.deepEqual(world.form.notice, [mayBePlaced], "the same order once more, so the last refusal is over");
  await world.answer(refusal("bad_body"));
  assert.deepEqual(world.form.notice, refusedInDoubt);
  assert.equal(world.form.canBeginNewOrder, true);
});

test("a sheet that could be cancelled ends the doubt", async () => {
  const world = await filled();
  await review(world, null);
  await review(world, cancelled);
  assert.deepEqual(world.form.notice, notPlaced);
  await review(world, refusal("bad_body"));
  assert.deepEqual(world.form.notice, refused);
  assert.equal(world.form.canBeginNewOrder, false);
});

test("the same answer after a lost one is a confirmed order", async () => {
  const world = await filled();
  await review(world, null);
  await review(world, confirmed);
  assert.deepEqual(world.sent("order.review"), [marketOrder, marketOrder]);
  assert.deepEqual(world.form.notice, ["Pesanan dikonfirmasi.", "Beli: 1,5 KOI", "Total: Rp15.675"]);
});
