import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { test } from "node:test";
import { builtPage } from "../../page/build.ts";
import { texts } from "../../page/texts.ts";

const inTheApp = new URL("../../../Sources/OrderPage/Page/", import.meta.url);
const source = new URL("../../page/", import.meta.url);
const html = readFileSync(new URL("index.html", source), "utf8");

test("the page in the app is built from the source", () => {
  const built = builtPage();
  // The folders count too, so an empty one is found.
  const folders = [...built.keys()].filter((name) => name.includes("/")).map((name) => name.replace(/\/[^/]*$/, ""));
  const names = [...new Set([...built.keys(), ...folders])];
  assert.deepEqual(readdirSync(inTheApp, { recursive: true }).sort(), names.sort(), "run make page");
  for (const [name, content] of built) {
    assert.equal(readFileSync(new URL(name, inTheApp), "utf8"), content, `${name} is old, run make page`);
  }
});

test("the built page has a script for each source and needs no other file", () => {
  const built = builtPage();
  for (const name of ["index.html", "page.css", "page/main.js", "page/texts.js", "bridge/index.js", "bridge/amount.js"]) {
    assert.equal(built.has(name), true, name);
  }
  assert.equal([...built.keys()].some((name) => name.includes("build") || name.includes(".d.")), false);
  for (const [name, content] of built) {
    if (!name.endsWith(".js")) continue;
    assert.equal(/\.ts\b|^(import|export) type|\binterface\b/m.test(content), false, `${name} is still TypeScript`);
    const base = new URL(name, "page://order/");
    for (const [, imported = ""] of content.matchAll(/ from "([^"]+)"/g)) {
      assert.equal(built.has(new URL(imported, base).pathname.slice(1)), true, `${name} imports ${imported}`);
    }
  }
});

test("every label of the page has a text", () => {
  const names = [...html.matchAll(/data-text="([^"]*)"/g)].map(([, name = ""]) => name);
  assert.equal(names.length > 10, true);
  const labels = Object.entries(texts.en).filter(([, text]) => typeof text === "string").map(([name]) => name);
  assert.deepEqual(names.filter((name) => !labels.includes(name)), []);
});

test("the page holds no script, no style and no words of its own", () => {
  assert.equal(html.includes(`content="default-src 'none'; script-src 'self'; style-src 'self'"`), true);
  assert.equal(/<style|\sstyle=|\son\w+=|<script[^>]*>[^<]/.test(html), false);
  const body = html.slice(html.indexOf("<body>")).replace(/<!--.*?-->/gs, "").replace(/<[^>]*>/g, "");
  assert.equal(body.trim(), "");
});

test("the page is as wide as the phone and reaches its edges", () => {
  assert.equal(html.includes(`name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover"`), true);
});

test("no text is put into the page as HTML", () => {
  for (const [name, content] of builtPage()) {
    assert.equal(/innerHTML|outerHTML|insertAdjacentHTML|setHTML|document\.write|DOMParser|\beval\b|new Function/.test(content),
      false, name);
  }
});
