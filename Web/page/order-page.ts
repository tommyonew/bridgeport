import { Bridge, type Connection, type OrderType } from "../bridge/index.ts";
import { check, edit, openForm, typeInto, type FieldName, type Form, type Side } from "./form.ts";
import { formScreen, openingScreen, type Screen } from "./screen.ts";
import { firstLanguage } from "./texts.ts";

/** Where the person goes on after something has changed. */
export type Place = "opening" | "price" | FieldName;

/** What the page needs from the browser. */
export type Surroundings = Pick<Connection, "send" | "wait"> & {
  symbol: string;
  /** The languages of the phone, best first. They count until the app has said the language. */
  languages: readonly string[];
  newOrderId: () => string;
  show: (screen: Screen, focus?: Place) => void;
};

/** The order page without its document. */
export class OrderPage {
  readonly #around: Surroundings;
  readonly #bridge: Bridge;
  #form: Form | undefined;

  constructor(around: Surroundings) {
    this.#around = around;
    this.#bridge = new Bridge({ send: around.send, wait: around.wait, onEvent: () => {} });
  }

  /** Opens the form. A person who has tapped “Try again” is then led to the price. */
  async start(focus?: "price"): Promise<void> {
    const { symbol, show } = this.#around;
    const language = firstLanguage(this.#around.languages);
    show(openingScreen(language, "opening"), focus && "opening");
    const reply = await this.#bridge.ask("session.start", { symbol });
    if (!reply.ok) return show(openingScreen(language, reply.error === "no_answer" ? "appSilent" : "openingFailed"));
    this.#form = openForm(symbol, reply.body);
    show(formScreen(this.#form), focus);
  }

  /** Takes a message that the app sent without being asked. */
  receive(_message: unknown): void {}

  /** Asks for the price of now. A person who has tapped “Try again” is then led to the price. */
  async readPrice(_focus?: "price"): Promise<void> {}

  choose(choice: { side: Side } | { type: OrderType }): void {
    this.#change((form) => edit(form, choice));
  }

  type(name: FieldName, text: string): void {
    this.#change((form) => typeInto(form, name, text));
  }

  /** The person has finished this field for now. */
  leave(name: FieldName): void {
    this.#change((form) => check(form, name));
  }

  /** Without a form there is nothing to change yet. */
  #change(update: (form: Form) => Form, focus?: Place): void {
    if (this.#form === undefined) return;
    this.#form = update(this.#form);
    this.#around.show(formScreen(this.#form), focus);
  }
}
