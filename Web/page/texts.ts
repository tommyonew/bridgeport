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
  newOrder: string;
};

const none = "";
const nothing: Texts = {
  formTitle: none, opening: none, openingFailed: none, appSilent: none, tryAgain: none, price: none,
  pricePaused: none, priceFailed: none, side: none, buy: none, sell: none, orderType: none, market: none,
  limit: none, quantity: none, limitPrice: none, understood: (_) => none, quantityMissing: none,
  limitPriceMissing: none, noNumber: none, zero: none, noDecimals: none, tooManyDecimals: (_) => none,
  unclear: none, writeOne: (_) => none, writeEither: (_, __) => none, reviewOrder: none, reviewing: none,
  confirmed: none, total: none, cancelled: none, refused: none, notAvailable: none, busy: none,
  unanswered: none, unsure: none, newOrder: none,
};

export const texts: Record<Language, Texts> = { en: nothing, id: nothing, tr: nothing };

/** The language of the page until the app has said its own. */
export function firstLanguage(_wanted: readonly string[]): Language {
  return "en";
}
