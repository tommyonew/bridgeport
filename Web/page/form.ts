import type { Order } from "../bridge/index.ts";

export type Side = Order["side"];
export type FieldName = "quantity" | "limitPrice";
