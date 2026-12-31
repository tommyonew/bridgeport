
import { readField,              } from "./field.js";




/** The text of a field. Once it was checked, the page says everything that is wrong with it. */


/** What the person may change. */


/** Whether the price on the page is the one of the app: yes, not while it is paused, or a newer one didn't come. */


/** Whether the app was asked to take the page away. */


/** How the last review ended. The way back to the prices belongs to a confirmed order and goes with it. */




/**
 * An earlier review of this order number is without an answer, so that order may be placed. The last answer was lost,
 * or it said nothing about that order, or it was a refusal: then the number may be used up, and only a new one helps.
 */


/** The open form. Its functions give a new one and change nothing. */











const emptyField        = { text: "", checked: false };

export function openForm(symbol        , session         , priceState            , orderId        )       {
  // The bridge refuses a session without order types.
  const [type = "limit"] = session.orderTypes;
  return { ...session, symbol, priceState, side: "buy", type, ...emptyOrder(orderId) };
}

/** What starts anew with each order number. */
function emptyOrder(orderId        ) {
  const fields = { quantity: emptyField, limitPrice: emptyField };
  return { ...fields, orderId, isReviewing: false, notice: undefined, doubt: undefined };
}

export function beginNewOrder(form      , orderId        )       {
  return form.isReviewing ? form : { ...form, ...emptyOrder(orderId) };
}

/** A price that is still on its way when the app pauses doesn't end the pause. */
export function withPrice(form      , price        )       {
  return { ...form, price, priceState: form.priceState === "paused" ? "paused" : "current" };
}

/** While the sheet is open, the form stays as the person sent it. */
export function edit(form      , entries                  )       {
  return form.isReviewing ? form : { ...form, ...entries, notice: undefined };
}

export function typeInto(form      , name           , text        )       {
  return edit(form, { [name]: { ...form[name], text } });
}

/** The person has finished a field. An empty one may still be filled, so it isn't called wrong yet. */
export function leave(form      , name           )       {
  return form[name].text === "" ? form : check(form, name);
}

function check(form      , name           )       {
  return { ...form, [name]: { ...form[name], checked: true } };
}

/** The order in the form, or the first field that is wrong. */
export function orderOf(form      )                    {
  const { orderId, symbol, side, type } = form;
  const quantity = read(form, "quantity");
  if ("problem" in quantity) return "quantity";
  const order = { orderId, symbol, side, quantity: quantity.amount };
  if (type === "market") return { ...order, type };
  const limitPrice = read(form, "limitPrice");
  return "problem" in limitPrice ? "limitPrice" : { ...order, type, limitPrice: limitPrice.amount };
}

/** Nothing is sent, and each field says what is wrong with it. How the last review ended is still true. */
export function refuseReview(form      )       {
  return check(check(form, "quantity"), "limitPrice");
}

export function startReview(form      )       {
  return { ...form, isReviewing: true, notice: undefined };
}

export function endReview(form      , order       , reply                       , nextOrderId        )       {
  const ended = { ...form, isReviewing: false };
  if (!reply.ok) return { ...ended, ...failure(reply.error, form.doubt !== undefined) };
  const { body } = reply;
  // The app opens no sheet for an order that is placed already, so “Cancel” ends every doubt.
  if (body.result === "cancelled") return { ...ended, notice: { name: body.result }, doubt: undefined };
  const notice         = { name: body.result, order, total: body.total, closing: "no" };
  return { ...ended, ...emptyOrder(nextOrderId), notice };
}

/** The answer may come when the person has begun the next order already. Then it changes nothing. */
export function withClosing(form      , order       , closing         )       {
  const { notice } = form;
  return notice?.name === "confirmed" && notice.order === order ? { ...form, notice: { ...notice, closing } } : form;
}



/** A refusal says nothing about an earlier order, so a doubt stays. */
function failure(error         , isInDoubt         )                                 {
  const doubt = isInDoubt ? "earlierOrder" : undefined;
  switch (error) {
    case "no_answer": return { notice: undefined, doubt: "unanswered" };
    case "busy": return { notice: { name: "busy" }, doubt };
    case "not_available": return { notice: { name: "notAvailable" }, doubt };
    // The app also refuses an order number that was confirmed with other contents.
    default:
      return isInDoubt ? { notice: { name: "notAccepted" }, doubt: "usedUp" } : { notice: { name: "refused" }, doubt };
  }
}

export function read(form      , name           )          {
  const { decimal } = form.format;
  return readField(form[name].text, { decimal, mostDecimals: mostDecimals(form, name) });
}

/** A price has at most as many decimals as the app shows. A quantity may use all that fit into a message. */
export function mostDecimals(form      , name           )         {
  return name === "limitPrice" ? form.format.decimals : 8;
}
