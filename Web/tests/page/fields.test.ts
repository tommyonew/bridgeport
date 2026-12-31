import assert from "node:assert/strict";
import { test } from "node:test";
import { World } from "./world.ts";

const withoutDecimals = "answer-session-start";
const limitOnly = "answer-session-start-limit-only";

test("a market order has no price field", async () => {
  const world = await World.open(withoutDecimals);
  assert.equal(world.form.type, "market");
  assert.equal(world.form.limitPrice, undefined);
  world.page.choose({ type: "limit" });
  assert.equal(world.form.type, "limit");
  world.page.type("limitPrice", "10500");
  assert.equal(world.form.limitPrice?.text, "10500");
  world.page.choose({ type: "market" });
  assert.equal(world.form.type, "market");
  assert.equal(world.form.limitPrice, undefined);
});

test("the side can be changed", async () => {
  const world = await World.open(withoutDecimals);
  world.page.choose({ side: "sell" });
  assert.equal(world.form.side, "sell");
  assert.equal(world.form.type, "market");
});

test("below the field stands how the page understood the number", async () => {
  const world = await World.open(limitOnly);
  world.page.type("quantity", "1250.5");
  assert.deepEqual(world.form.quantity, {
    text: "1250.5", understood: "1.250,5 KOI olarak anlaşıldı", problem: "",
  });
  world.page.type("limitPrice", "1250,5");
  assert.deepEqual(world.form.limitPrice, {
    text: "1250,5", understood: "₺1.250,50 olarak anlaşıldı", problem: "",
  });
});

test("an unclear number says how to write it", async () => {
  const world = await World.open(withoutDecimals);
  world.page.choose({ type: "limit" });
  world.page.type("quantity", "1.250");
  assert.deepEqual(world.form.quantity, { text: "1.250", understood: "", problem: "Tulis 1250 atau 1,25." });
  world.page.type("quantity", "1.255");
  assert.equal(world.form.quantity?.problem, "Tulis 1255 atau 1,2550.");
  world.page.type("quantity", "00.125");
  assert.equal(world.form.quantity?.problem, "Angka ini kurang jelas.");
  // A price without decimals can't be 1,25 here.
  world.page.type("limitPrice", "1.250");
  assert.equal(world.form.limitPrice?.problem, "Tulis 1250.");
  world.page.type("limitPrice", "1250");
  assert.deepEqual(world.form.limitPrice, { text: "1250", understood: "Dibaca sebagai Rp1.250", problem: "" });
});

test("a price with too many decimals says how many there may be", async () => {
  const world = await World.open(limitOnly);
  world.page.type("limitPrice", "10,5555");
  assert.equal(world.form.limitPrice?.problem, "Çok fazla ondalık basamak var. En fazla 2 olabilir.");
  const without = await World.open(withoutDecimals);
  without.page.choose({ type: "limit" });
  without.page.type("limitPrice", "10,5");
  assert.equal(without.form.limitPrice?.problem, "Tulis harga tanpa desimal.");
});

test("a number that can only get worse says so while the person types", async () => {
  const world = await World.open(withoutDecimals);
  world.page.type("quantity", "1,12345678");
  assert.equal(world.form.quantity?.problem, "");
  world.page.type("quantity", "1,123456789");
  assert.equal(world.form.quantity?.problem, "Terlalu banyak desimal. Maksimal 8.");
  world.page.type("quantity", "123456789012");
  assert.equal(world.form.quantity?.problem, "");
  world.page.type("quantity", "1234567890123");
  assert.equal(world.form.quantity?.problem, "Angka ini terlalu besar.");
  void world.page.review();
  assert.deepEqual(world.sent("order.review"), []);

  const turkish = await World.open(limitOnly);
  turkish.page.type("limitPrice", "1234567890123");
  assert.equal(turkish.form.limitPrice?.problem, "Bu sayı çok büyük.");
  turkish.page.type("limitPrice", "1,123456789");
  assert.equal(turkish.form.limitPrice?.problem, "Çok fazla ondalık basamak var. En fazla 2 olabilir.");
});

test("a number that is not finished yet is not called wrong until the field is left", async () => {
  for (const [text, problem] of [
    ["1,", "Angka ini tidak valid."], ["0", "Masukkan angka lebih dari nol."],
  ] as const) {
    const fresh = await World.open(withoutDecimals);
    fresh.page.type("quantity", text);
    assert.deepEqual(fresh.form.quantity, { text, understood: "", problem: "" });
    fresh.page.leave("quantity");
    assert.deepEqual(fresh.form.quantity, { text, understood: "", problem });
    fresh.page.type("quantity", `${text},`);
    assert.equal(fresh.form.quantity?.problem === "", false, "a field that was left keeps saying what is wrong");
    fresh.page.type("quantity", "15");
    assert.deepEqual(fresh.form.quantity, { text: "15", understood: "Dibaca sebagai 15 KOI", problem: "" });
  }
});

test("an empty field is missing only when the order is to be reviewed", async () => {
  const world = await World.open(withoutDecimals);
  world.page.choose({ type: "limit" });
  world.page.leave("quantity");
  assert.deepEqual(world.form.quantity, { text: "", understood: "", problem: "" });
  void world.page.review();
  assert.deepEqual(world.form.quantity, { text: "", understood: "", problem: "Masukkan jumlah." });
  assert.deepEqual(world.form.limitPrice, { text: "", understood: "", problem: "Masukkan harga limit." });
});
