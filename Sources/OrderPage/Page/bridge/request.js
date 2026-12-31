import { amountText,             } from "./amount.js";

/** An order as the page asks for it. The app checks it again, and nobody has confirmed it yet. */





/** What the page says with each request. */







/** A request as it stands in a message. Each field is text, an amount too. */


export function writeRequest                                  (name      , body                     )                 {
  return { v: 1, name, body: writeBody[name](body) };
}

// Each field is named here, because the app refuses a message with a field too many.
const writeBody                                                                                           = {
  "session.start": ({ symbol }) => ({ symbol }),
  "price.read": ({ symbol }) => ({ symbol }),
  "order.review": writeOrder,
  "page.close": () => ({}),
};

function writeOrder(order       )                         {
  const { orderId, symbol, side, type } = order;
  const fields = { orderId, symbol, side, type, quantity: amountText(order.quantity) };
  return order.type === "limit" ? { ...fields, limitPrice: amountText(order.limitPrice) } : fields;
}
