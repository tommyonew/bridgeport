import type { Amount } from "./amount.ts";

export type OrderType = "market" | "limit";

/** The languages of the texts, by the codes that the browser uses as well. */
export type Language = "en" | "id" | "tr";

export type CoinPrice = { symbol: string; price: Amount };
