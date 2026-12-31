import assert from "node:assert/strict";
import { test } from "node:test";
import { firstLanguage, texts, type Texts } from "../../page/texts.ts";

/** A text as the person sees it, with marks where the page puts its values. */
function written(text: Texts[keyof Texts]): string {
  return typeof text === "string" ? text : text("<1>", "<2>");
}

test("every text exists in every language", () => {
  assert.deepEqual(Object.keys(texts), ["en", "id", "tr"]);
  const names = Object.keys(texts.en).sort();
  for (const [language, all] of Object.entries(texts)) {
    assert.deepEqual(Object.keys(all).sort(), names, language);
    for (const [name, text] of Object.entries(all)) {
      assert.equal(written(text).trim() === "", false, `${name} in ${language} is empty`);
      assert.equal(written(text).trim(), written(text), `${name} in ${language} has a space at an end`);
    }
  }
});

test("every language names the same values", () => {
  for (const [language, all] of Object.entries(texts)) {
    for (const [name, text] of Object.entries(all)) {
      const marks = written(text).match(/<\d>/g) ?? [];
      const wanted = ["<1>", "<2>"].slice(0, typeof text === "string" ? 0 : text.length);
      assert.deepEqual(marks.sort(), wanted, `${name} in ${language}`);
    }
  }
});

test("only words that are the same in both languages are the same", () => {
  const same = (one: Texts, other: Texts) => Object.entries(one)
    .filter(([name, text]) => written(text) === written(other[name as keyof Texts])).map(([name]) => name);
  assert.deepEqual(same(texts.en, texts.id), ["market", "limit", "total"]);
  assert.deepEqual(same(texts.en, texts.tr), ["limit"]);
  assert.deepEqual(same(texts.id, texts.tr), ["limit"]);
});

test("the same things have the same names as in the app", () => {
  const words = ["formTitle", "price", "tryAgain", "side", "buy", "sell", "quantity", "total"] as const;
  assert.deepEqual(words.map((word) => texts.en[word]), [
    "New order", "Price", "Try again", "Side", "Buy", "Sell", "Quantity", "Total",
  ]);
  assert.deepEqual(words.map((word) => texts.id[word]), [
    "Pesanan baru", "Harga", "Coba lagi", "Transaksi", "Beli", "Jual", "Jumlah", "Total",
  ]);
  assert.deepEqual(words.map((word) => texts.tr[word]), [
    "Yeni emir", "Fiyat", "Tekrar dene", "İşlem", "Alış", "Satış", "Miktar", "Toplam",
  ]);
});

test("a cancelled order speaks only of itself, because an earlier one may be placed", () => {
  assert.deepEqual([texts.en.cancelled, texts.id.cancelled, texts.tr.cancelled], [
    "Cancelled. This order was not placed.", "Dibatalkan. Pesanan ini tidak dibuat.", "Vazgeçildi. Bu emir verilmedi.",
  ]);
});

test("the order that is open may be this one, so it is not called another one", () => {
  assert.deepEqual([texts.en.busy, texts.id.busy, texts.tr.busy], [
    "An order is still open. Finish that one first.", "Masih ada pesanan yang terbuka. Selesaikan dulu.",
    "Hâlâ açık bir emir var. Önce onu tamamlayın.",
  ]);
});

test("a doubt says what is known, and what to do only as long as it can be done", () => {
  assert.deepEqual([texts.en.notAccepted, texts.id.notAccepted, texts.tr.notAccepted], [
    "The app didn’t accept this order.", "Aplikasi tidak menerima pesanan ini.", "Uygulama bu emri kabul etmedi.",
  ]);
  assert.deepEqual([texts.en.earlierOrder, texts.id.earlierOrder, texts.tr.earlierOrder], [
    "An earlier order may already be placed.", "Pesanan sebelumnya mungkin sudah dibuat.",
    "Önceki emriniz verilmiş olabilir.",
  ]);
  assert.deepEqual([texts.en.onlyIfAnother, texts.id.onlyIfAnother, texts.tr.onlyIfAnother], [
    "Start a new order only if you want another one.", "Buat pesanan baru hanya jika Anda ingin memesan lagi.",
    "Yalnızca bir emir daha istiyorsanız yeni emir verin.",
  ]);
});

test("the price that did not come says the same in each language", () => {
  assert.deepEqual([texts.en.priceFailed, texts.id.priceFailed, texts.tr.priceFailed], [
    "The price couldn’t be updated.", "Harga gagal diperbarui.", "Fiyat alınamadı.",
  ]);
});

test("the way back names the prices", () => {
  assert.deepEqual([texts.en.backToPrices, texts.id.backToPrices, texts.tr.backToPrices], [
    "Back to prices", "Kembali ke daftar harga", "Fiyatlara dön",
  ]);
});

test("the advice reads as in the spec", () => {
  assert.equal(texts.en.writeEither("1250", "1,25"), "Write 1250 or 1,25.");
});

test("before the app has said its language, the first one of the phone counts that the page has", () => {
  assert.equal(firstLanguage(["tr"]), "tr");
  assert.equal(firstLanguage(["fr-FR", "id-XX", "en"]), "id");
  assert.equal(firstLanguage(["TR-xx"]), "tr");
  assert.equal(firstLanguage(["fr", "de"]), "en");
  assert.equal(firstLanguage(["idk"]), "en");
  assert.equal(firstLanguage([]), "en");
});
