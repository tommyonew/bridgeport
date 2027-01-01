




/** Copies the screen into the document, always as text and never as HTML. */
export function show({ language, texts, opening, form }        , focus        )       {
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
export function listen(page           )       {
  for (const side of ["buy", "sell"]         ) on("change", side, () => page.choose({ side }));
  for (const type of ["market", "limit"]         ) on("change", type, () => page.choose({ type }));
  for (const name of ["quantity", "limitPrice"]         ) {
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

function showLabels(texts       )       {
  const words                          = texts;
  for (const label of document.querySelectorAll             ("[data-text]")) {
    writeInto(label, String(words[label.dataset.text ?? ""]));
  }
}

function showForm(form            , texts       )       {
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

function showField(name           , field                         )       {
  element(`${name}-row`).hidden = field === undefined;
  if (field === undefined) return;
  const box = input(name);
  box.value = field.text;
  box.ariaInvalid = String(field.problem !== "");
  write(`${name}-understood`, field.understood);
  write(`${name}-problem`, field.problem);
}

/** WebKit puts it before the number, where the next digit would make another one. A cursor inside stays. */
function putCursorBehind(box                  )       {
  if (box.selectionStart === 0 && box.selectionEnd === 0) box.setSelectionRange(box.value.length, box.value.length);
}

function write(id        , text        )       {
  writeInto(element(id), text);
}

/** Leaves a text alone that is right already, because VoiceOver would lose its place or read it again. */
function writeInto(place             , text        )       {
  if (place.textContent !== text) place.textContent = text;
}

function on(event        , id        , react                        )       {
  element(id).addEventListener(event, react);
}

function input(id        )                   {
  const found = element(id);
  if (!(found instanceof HTMLInputElement)) throw new TypeError(`“${id}” is no input.`);
  return found;
}

function element(id        )              {
  const found = document.getElementById(id);
  if (found === null) throw new TypeError(`The page has no “${id}”.`);
  return found;
}
