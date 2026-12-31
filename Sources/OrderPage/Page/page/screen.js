import { showAmount,                                            } from "../bridge/index.js";

import { mostDecimals, read,                                      } from "./form.js";
import { texts,            } from "./texts.js";

/** What the page shows, as plain values. The document only copies them. */


/** Stands there until the form is open. */






















/** Below a field stands how the page understood it, or what is wrong. */


export function openingScreen(language          , state                                           )         {
  const opening = { text: texts[language][state], canTryAgain: state !== "opening" };
  return { language, texts: texts[language], opening };
}

export function formScreen(form      )         {
  const { language, symbol, side, type } = form;
  const screen             = {
    symbol, side, type,
    types: form.orderTypes,
    price: showAmount(form.price, form.format),
    priceNote: priceNote(form),
    canReadPrice: form.priceState === "failed",
    quantity: fieldScreen(form, "quantity"),
    isReviewing: form.isReviewing,
    notice: [...noticeLines(form), ...doubtLines(form)],
    canBeginNewOrder: canBeginNewOrder(form),
  };
  if (type === "limit") screen.limitPrice = fieldScreen(form, "limitPrice");
  if (form.notice?.name === "confirmed") {
    const { closing } = form.notice;
    screen.closing = { isAsked: closing === "asked", problem: closing === "failed" ? texts[language].appSilent : "" };
  }
  return { language, texts: texts[language], form: screen };
}

function priceNote({ language, priceState }      )         {
  switch (priceState) {
    case "current": return "";
    case "paused": return texts[language].pricePaused;
    case "failed": return texts[language].priceFailed;
  }
}

function noticeLines(form      )           {
  const { notice } = form;
  if (notice === undefined) return [];
  const words = texts[form.language];
  if (notice.name !== "confirmed") return [words[notice.name]];
  const { side, quantity } = notice.order;
  return [
    words.confirmed,
    `${words[side]}: ${shown(form, "quantity", quantity)}`,
    `${words.total}: ${showAmount(notice.total, form.format)}`,
  ];
}

function doubtLines(form      )           {
  const words = texts[form.language];
  if (form.doubt === undefined) return [];
  if (form.doubt === "unanswered") return [words.unanswered];
  return canBeginNewOrder(form) ? [words.earlierOrder, words.onlyIfAnother] : [words.earlierOrder];
}

/** Nothing begins under the sheet. */
function canBeginNewOrder(form      )          {
  return form.doubt === "usedUp" && !form.isReviewing;
}

function fieldScreen(form      , name           )              {
  const { text, checked } = form[name];
  const reading = read(form, name);
  if ("amount" in reading) {
    return { text, understood: texts[form.language].understood(shown(form, name, reading.amount)), problem: "" };
  }
  return { text, understood: "", problem: checked || !mayBeUnfinished(reading) ? problemText(form, name, reading) : "" };
}

function shown(form      , name           , amount        )         {
  if (name === "limitPrice") return showAmount(amount, form.format);
  return `${showAmount(amount, { ...form.format, sign: "", decimals: 0 })} ${form.symbol}`;
}



/** On the way to 0,5 somebody types “0” and “0,”, and neither is a mistake. */
function mayBeUnfinished({ problem }         )          {
  return problem === "empty" || problem === "zero" || problem === "not_an_amount";
}

function problemText(form      , name           , reading         )         {
  const words = texts[form.language];
  const most = mostDecimals(form, name);
  switch (reading.problem) {
    case "empty": return name === "quantity" ? words.quantityMissing : words.limitPriceMissing;
    case "not_an_amount": return words.noNumber;
    case "zero": return words.zero;
    case "too_large": return words.tooLarge;
    case "too_many_decimals": return most === 0 ? words.noDecimals : words.tooManyDecimals(String(most));
    case "unclear": return advice(words, reading.clearWays);
  }
}

function advice(words       , [way, other]          )         {
  if (way === undefined) return words.unclear;
  return other === undefined ? words.writeOne(way) : words.writeEither(way, other);
}
