import type { Amount, Order, Session } from "../bridge/index.ts";
import { readField, type Reading } from "./field.ts";

export type Side = Order["side"];
export type FieldName = "quantity" | "limitPrice";

/** The text of a field. Once it was checked, the page says everything that is wrong with it. */
type Field = { text: string; checked: boolean };

/** What the person may change. */
type Entries = { side: Side; type: Order["type"] } & Record<FieldName, Field>;

/** Whether the price on the page is the one of the app: yes, not while it is paused, or a newer one didn't come. */
export type PriceState = "current" | "paused" | "failed";

/** The open form. Its functions give a new one and change nothing. */
export type Form = Entries & Session & { symbol: string; priceState: PriceState };

const emptyField: Field = { text: "", checked: false };

export function openForm(symbol: string, session: Session, priceState: PriceState): Form {
  // The bridge refuses a session without order types.
  const [type = "limit"] = session.orderTypes;
  return { ...session, symbol, priceState, side: "buy", type, quantity: emptyField, limitPrice: emptyField };
}

/** A price that is still on its way when the app pauses doesn't end the pause. */
export function withPrice(form: Form, price: Amount): Form {
  return { ...form, price, priceState: form.priceState === "paused" ? "paused" : "current" };
}

export function edit(form: Form, entries: Partial<Entries>): Form {
  return { ...form, ...entries };
}

export function typeInto(form: Form, name: FieldName, text: string): Form {
  return edit(form, { [name]: { ...form[name], text } });
}

export function check(form: Form, name: FieldName): Form {
  return { ...form, [name]: { ...form[name], checked: true } };
}

export function read(form: Form, name: FieldName): Reading {
  const { decimal } = form.format;
  return readField(form[name].text, { decimal, mostDecimals: mostDecimals(form, name) });
}

/** A price has at most as many decimals as the app shows. A quantity may use all that fit into a message. */
export function mostDecimals(form: Form, name: FieldName): number {
  return name === "limitPrice" ? form.format.decimals : 8;
}
