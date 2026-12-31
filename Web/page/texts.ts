import type { Language } from "../bridge/index.ts";

/** Every text of the page. The app has its own, and the same things have the same names there. */
export type Texts = {
  formTitle: string;
  opening: string;
  openingFailed: string;
  appSilent: string;
  tryAgain: string;
  price: string;
  pricePaused: string;
  priceFailed: string;
  side: string;
  buy: string;
  sell: string;
  orderType: string;
  market: string;
  limit: string;
  quantity: string;
  limitPrice: string;
  understood: (amount: string) => string;
  quantityMissing: string;
  limitPriceMissing: string;
  noNumber: string;
  zero: string;
  tooLarge: string;
  noDecimals: string;
  tooManyDecimals: (most: string) => string;
  unclear: string;
  writeOne: (way: string) => string;
  writeEither: (way: string, other: string) => string;
  reviewOrder: string;
  reviewing: string;
  confirmed: string;
  total: string;
  cancelled: string;
  refused: string;
  notAvailable: string;
  busy: string;
  unanswered: string;
  unsure: string;
  earlierOrder: string;
  newOrder: string;
  backToPrices: string;
};

const en: Texts = {
  formTitle: "New order",
  opening: "Opening the order form…",
  openingFailed: "The order form didn’t open.",
  appSilent: "The app didn’t answer.",
  tryAgain: "Try again",
  price: "Price",
  pricePaused: "The price is paused.",
  priceFailed: "The price couldn’t be updated.",
  side: "Side",
  buy: "Buy",
  sell: "Sell",
  orderType: "Order type",
  market: "Market",
  limit: "Limit",
  quantity: "Quantity",
  limitPrice: "Limit price",
  understood: (amount) => `Understood as ${amount}`,
  quantityMissing: "Enter a quantity.",
  limitPriceMissing: "Enter a limit price.",
  noNumber: "This isn’t a valid number.",
  zero: "Enter more than zero.",
  tooLarge: "This number is too large.",
  noDecimals: "Write the price without decimals.",
  tooManyDecimals: (most) => `Too many decimals. The most is ${most}.`,
  unclear: "This number isn’t clear.",
  writeOne: (way) => `Write ${way}.`,
  writeEither: (way, other) => `Write ${way} or ${other}.`,
  reviewOrder: "Review order",
  reviewing: "Waiting for your confirmation…",
  confirmed: "Order confirmed.",
  total: "Total",
  cancelled: "Cancelled. This order was not placed.",
  refused: "The app didn’t accept this order. Check what you entered.",
  notAvailable: "This order type isn’t available.",
  busy: "An order is still open. Finish that one first.",
  unanswered: "The app gave no clear answer, so your order may already be placed. Review it again without changing "
    + "anything. It won’t be placed twice.",
  unsure: "The app didn’t accept this order. An earlier one may already be placed. Start a new order only if you "
    + "want another one.",
  earlierOrder: "An earlier order may already be placed.",
  newOrder: "Start a new order",
  backToPrices: "Back to prices",
};

const id: Texts = {
  formTitle: "Pesanan baru",
  opening: "Membuka formulir pesanan…",
  openingFailed: "Formulir pesanan gagal dibuka.",
  appSilent: "Aplikasi tidak merespons.",
  tryAgain: "Coba lagi",
  price: "Harga",
  pricePaused: "Harga sedang dijeda.",
  priceFailed: "Harga gagal diperbarui.",
  side: "Transaksi",
  buy: "Beli",
  sell: "Jual",
  orderType: "Jenis pesanan",
  market: "Market",
  limit: "Limit",
  quantity: "Jumlah",
  limitPrice: "Harga limit",
  understood: (amount) => `Dibaca sebagai ${amount}`,
  quantityMissing: "Masukkan jumlah.",
  limitPriceMissing: "Masukkan harga limit.",
  noNumber: "Angka ini tidak valid.",
  zero: "Masukkan angka lebih dari nol.",
  tooLarge: "Angka ini terlalu besar.",
  noDecimals: "Tulis harga tanpa desimal.",
  tooManyDecimals: (most) => `Terlalu banyak desimal. Maksimal ${most}.`,
  unclear: "Angka ini kurang jelas.",
  writeOne: (way) => `Tulis ${way}.`,
  writeEither: (way, other) => `Tulis ${way} atau ${other}.`,
  reviewOrder: "Periksa pesanan",
  reviewing: "Menunggu konfirmasi Anda…",
  confirmed: "Pesanan dikonfirmasi.",
  total: "Total",
  cancelled: "Dibatalkan. Pesanan ini tidak dibuat.",
  refused: "Aplikasi tidak menerima pesanan ini. Periksa isian Anda.",
  notAvailable: "Jenis pesanan ini tidak tersedia.",
  busy: "Masih ada pesanan yang terbuka. Selesaikan dulu.",
  unanswered: "Tidak ada jawaban yang jelas dari aplikasi, jadi pesanan Anda mungkin sudah dibuat. Periksa lagi "
    + "tanpa mengubah apa pun. Pesanan tidak akan dibuat dua kali.",
  unsure: "Aplikasi tidak menerima pesanan ini. Pesanan sebelumnya mungkin sudah dibuat. Buat pesanan baru hanya "
    + "jika Anda ingin memesan lagi.",
  earlierOrder: "Pesanan sebelumnya mungkin sudah dibuat.",
  newOrder: "Buat pesanan baru",
  backToPrices: "Kembali ke daftar harga",
};

const tr: Texts = {
  formTitle: "Yeni emir",
  opening: "Emir formu açılıyor…",
  openingFailed: "Emir formu açılamadı.",
  appSilent: "Uygulama yanıt vermedi.",
  tryAgain: "Tekrar dene",
  price: "Fiyat",
  pricePaused: "Fiyat duraklatıldı.",
  priceFailed: "Fiyat güncellenemedi.",
  side: "İşlem",
  buy: "Alış",
  sell: "Satış",
  orderType: "Emir türü",
  market: "Piyasa",
  limit: "Limit",
  quantity: "Miktar",
  limitPrice: "Limit fiyatı",
  understood: (amount) => `${amount} olarak anlaşıldı`,
  quantityMissing: "Miktar girin.",
  limitPriceMissing: "Limit fiyatı girin.",
  noNumber: "Bu geçerli bir sayı değil.",
  zero: "Sıfırdan büyük bir sayı girin.",
  tooLarge: "Bu sayı çok büyük.",
  noDecimals: "Fiyatı ondalık basamak olmadan yazın.",
  tooManyDecimals: (most) => `Çok fazla ondalık basamak var. En fazla ${most} olabilir.`,
  unclear: "Bu sayı net değil.",
  writeOne: (way) => `${way} yazın.`,
  writeEither: (way, other) => `${way} veya ${other} yazın.`,
  reviewOrder: "Emri kontrol et",
  reviewing: "Onayınız bekleniyor…",
  confirmed: "Emir onaylandı.",
  total: "Toplam",
  cancelled: "Vazgeçildi. Bu emir verilmedi.",
  refused: "Uygulama bu emri kabul etmedi. Girdiğiniz bilgileri kontrol edin.",
  notAvailable: "Bu emir türü kullanılamıyor.",
  busy: "Hâlâ açık bir emir var. Önce onu tamamlayın.",
  unanswered: "Uygulamadan net bir yanıt gelmedi. Emriniz verilmiş olabilir. Hiçbir şeyi değiştirmeden yeniden "
    + "kontrol edin. Emir iki kez verilmez.",
  unsure: "Uygulama bu emri kabul etmedi. Önceki emriniz verilmiş olabilir. Yalnızca bir emir daha istiyorsanız "
    + "yeni emir verin.",
  earlierOrder: "Önceki emriniz verilmiş olabilir.",
  newOrder: "Yeni emir ver",
  backToPrices: "Fiyatlara dön",
};

export const texts: Record<Language, Texts> = { en, id, tr };

/** The language of the page until the app has said its own. */
export function firstLanguage(wanted: readonly string[]): Language {
  return wanted.map((tag) => tag.toLowerCase().split("-")[0]).find(isLanguage) ?? "en";
}

function isLanguage(code: string | undefined): code is Language {
  return code !== undefined && Object.hasOwn(texts, code);
}
