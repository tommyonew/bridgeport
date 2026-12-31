import { amountText, type Amount } from "./amount.ts";

/** An order as the page asks for it. The app checks it again, and nobody has confirmed it yet. */
export type Order = { orderId: string; symbol: string; side: "buy" | "sell"; quantity: Amount } & (
  | { type: "market" }
  | { type: "limit"; limitPrice: Amount }
);

/** What the page says with each request. */
export type RequestBodies = {
  "session.start": { symbol: string };
  "price.read": { symbol: string };
  "order.review": Order;
  "page.close": Record<string, never>;
};

/** A request as it stands in a message. Each field is text, an amount too. */
export type RequestMessage = { v: 1; name: string; body: Record<string, string> };

export function writeRequest<Name extends keyof RequestBodies>(name: Name, body: RequestBodies[Name]): RequestMessage {
  return { v: 1, name, body: writeBody[name](body) };
}

// Each field is named here, because the app refuses a message with a field too many.
const writeBody: { [Name in keyof RequestBodies]: (body: RequestBodies[Name]) => Record<string, string> } = {
  "session.start": ({ symbol }) => ({ symbol }),
  "price.read": ({ symbol }) => ({ symbol }),
  "order.review": writeOrder,
  "page.close": () => ({}),
};

function writeOrder(order: Order): Record<string, string> {
  const { orderId, symbol, side, type } = order;
  const fields = { orderId, symbol, side, type, quantity: amountText(order.quantity) };
  return order.type === "limit" ? { ...fields, limitPrice: amountText(order.limitPrice) } : fields;
}
