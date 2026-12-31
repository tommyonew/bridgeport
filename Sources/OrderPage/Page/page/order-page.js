import { Bridge,                                                } from "../bridge/index.js";
import {
  beginNewOrder, edit, endReview, leave, openForm, orderOf, refuseReview, startReview, typeInto, withClosing,
  withPrice,
} from "./form.js";
import { formScreen, openingScreen,             } from "./screen.js";
import { firstLanguage } from "./texts.js";

/** Where the person goes on after something has changed. */


/** What the page needs from the browser. */








/** The order page without its document. */
export class OrderPage {
           #around              ;
           #bridge        ;
  #form                  ;
  #isPaused = false;
  /** Counts what makes an older question for the price worthless: a price, a pause and a newer question. */
  #priceNews = 0;

  constructor(around              ) {
    this.#around = around;
    this.#bridge = new Bridge({ send: around.send, wait: around.wait, onEvent: (event) => this.#hear(event) });
  }

  /** Opens the form. A person who has tapped “Try again” is then led to the price. */
  async start(focus          )                {
    const { symbol, languages, newOrderId, show } = this.#around;
    const language = firstLanguage(languages);
    show(openingScreen(language, "opening"), focus && "opening");
    const reply = await this.#bridge.ask("session.start", { symbol });
    if (!reply.ok) return show(openingScreen(language, reply.error === "no_answer" ? "appSilent" : "openingFailed"));
    this.#form = openForm(symbol, reply.body, this.#isPaused ? "paused" : "current", newOrderId());
    show(formScreen(this.#form), focus);
  }

  /** Takes a message that the app sent without being asked. */
  receive(message         )       {
    this.#bridge.receive(message);
  }

  /** Asks for the price of now. A person who has tapped “Try again” is then led to the price. */
  async readPrice(focus          )                {
    if (this.#form === undefined) return;
    const { symbol } = this.#around;
    const news = this.#priceNews += 1;
    this.#change((form) => ({ ...form, priceState: "current" }), focus);
    const reply = await this.#bridge.ask("price.read", { symbol });
    if (news !== this.#priceNews) return;
    const price = reply.ok && reply.body.symbol === symbol ? reply.body.price : undefined;
    this.#change((form) => price === undefined ? { ...form, priceState: "failed" } : withPrice(form, price));
  }

  choose(choice                                      )       {
    this.#change((form) => edit(form, choice));
  }

  type(name           , text        )       {
    this.#change((form) => typeInto(form, name, text));
  }

  /** The person has finished this field for now. */
  leave(name           )       {
    this.#change((form) => leave(form, name));
  }

  /** Asks the app to show the order on its sheet, where the person decides. */
  async review()                {
    if (this.#form === undefined || this.#form.isReviewing) return;
    const order = orderOf(this.#form);
    if (typeof order === "string") return this.#change(refuseReview, order);
    this.#change(startReview);
    const reply = await this.#bridge.ask("order.review", order);
    this.#change((form) => endReview(form, order, reply, this.#around.newOrderId()), "notice");
  }

  beginNewOrder()       {
    this.#change((form) => beginNewOrder(form, this.#around.newOrderId()), "quantity");
  }

  /** Asks the app to take the page away and to show the prices again. */
  async close()                {
    const notice = this.#form?.notice;
    if (notice?.name !== "confirmed" || notice.closing === "asked") return;
    const { order } = notice;
    this.#change((form) => withClosing(form, order, "asked"));
    const reply = await this.#bridge.ask("page.close", {});
    if (!reply.ok) this.#change((form) => withClosing(form, order, "failed"));
  }

  #hear({ name, body }          )       {
    if (name === "app.active") return this.#pause(!body.active);
    if (body.symbol !== this.#around.symbol) return;
    this.#priceNews += 1;
    this.#change((form) => withPrice(form, body.price));
  }

  #pause(isPaused         )       {
    this.#isPaused = isPaused;
    if (!isPaused) return void this.readPrice();
    this.#priceNews += 1;
    this.#change((form) => ({ ...form, priceState: "paused" }));
  }

  /** Without a form there is nothing to change yet. */
  #change(update                      , focus        )       {
    if (this.#form === undefined) return;
    this.#form = update(this.#form);
    this.#around.show(formScreen(this.#form), focus);
  }
}
