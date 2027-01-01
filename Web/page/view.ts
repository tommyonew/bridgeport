import type { FieldName } from "./form.ts";
import type { OrderPage, Place } from "./order-page.ts";
import type { FieldScreen, FormScreen, Screen } from "./screen.ts";
import type { Texts } from "./texts.ts";

/** Copies the screen into the document, always as text and never as HTML. */
export function show({ language, texts, opening, form }: Screen, focus?: Place): void {
  document.documentElement.lang = language;
  showLabels(texts);
  element("start").hidden = opening === undefined;
  element("form").hidden = form === undefined;
  if (opening !== undefined) {
    write("opening", opening.text);
    element("start-again").hidden = !opening.canTryAgain;
  }
  if (form !== undefined) showForm(form, texts);
  if (focus !== undefined) element(focus).focus();
}

/** Passes on what the person does. */
export function listen(page: OrderPage): void {
  for (const side of ["buy", "sell"] as const) on("change", side, () => page.choose({ side }));
  for (const type of ["market", "limit"] as const) on("change", type, () => page.choose({ type }));
  for (const name of ["quantity", "limitPrice"] as const) {
    on("input", name, () => page.type(name, input(name).value));
    on("change", name, () => page.leave(name));
    // A moment later, because WebKit places the cursor only after this event.
    on("focus", name, () => void setTimeout(() => putCursorBehind(input(name))));
  }
  on("click", "start-again", () => void page.start("price"));
  on("click", "price-again", () => void page.readPrice("price"));
  on("click", "new-order", () => page.beginNewOrder());
  on("click", "close", () => void page.close());
  on("submit", "form", (event) => {
    event.preventDefault();
    void page.review();
  });
}

function showLabels(texts: Texts): void {
  const words: Record<string, unknown> = texts;
  for (const label of document.querySelectorAll<HTMLElement>("[data-text]")) {
    writeInto(label, String(words[label.dataset.text ?? ""]));
  }
}

function showForm(form: FormScreen, texts: Texts): void {
  write("symbol", form.symbol);
  write("price-amount", form.price);
  write("price-note", form.priceNote);
  element("price-again").hidden = !form.canReadPrice;
  input(form.side).checked = true;
  input(form.type).checked = true;
  element("types").hidden = form.types.length < 2;
  showField("quantity", form.quantity);
  showField("limitPrice", form.limitPrice);
  for (const id of ["fields", "review"]) element(id).toggleAttribute("disabled", form.isReviewing);
  write("review", form.isReviewing ? texts.reviewing : texts.reviewOrder);
  write("notice", form.notice.join("\n"));
  element("notice").hidden = form.notice.length === 0;
  element("new-order").hidden = !form.canBeginNewOrder;
  element("way-back").hidden = form.closing === undefined;
  // Not switched off, because then it would lose the focus.
  element("close").ariaDisabled = String(form.closing?.isAsked === true);
  write("close-problem", form.closing?.problem ?? "");
}

function showField(name: FieldName, field: FieldScreen | undefined): void {
  element(`${name}-row`).hidden = field === undefined;
  if (field === undefined) return;
  const box = input(name);
  box.value = field.text;
  box.ariaInvalid = String(field.problem !== "");
  write(`${name}-understood`, field.understood);
  write(`${name}-problem`, field.problem);
}

/** WebKit puts it before the number, where the next digit would make another one. A cursor inside stays. */
function putCursorBehind(box: HTMLInputElement): void {
  if (box.selectionStart === 0 && box.selectionEnd === 0) box.setSelectionRange(box.value.length, box.value.length);
}

function write(id: string, text: string): void {
  writeInto(element(id), text);
}

/** Leaves a text alone that is right already, because VoiceOver would lose its place or read it again. */
function writeInto(place: HTMLElement, text: string): void {
  if (place.textContent !== text) place.textContent = text;
}

function on(event: string, id: string, react: (event: Event) => void): void {
  element(id).addEventListener(event, react);
}

function input(id: string): HTMLInputElement {
  const found = element(id);
  if (!(found instanceof HTMLInputElement)) throw new TypeError(`“${id}” is no input.`);
  return found;
}

function element(id: string): HTMLElement {
  const found = document.getElementById(id);
  if (found === null) throw new TypeError(`The page has no “${id}”.`);
  return found;
}
