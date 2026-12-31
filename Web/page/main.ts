import { OrderPage } from "./order-page.ts";
import { listen, show } from "./view.ts";

declare global {
  interface Window {
    /** Comes from the app. */
    webkit: { messageHandlers: { bridge: { postMessage: (message: unknown) => Promise<unknown> } } };
    /** The app calls it with an event as its argument. */
    bridge: { receive: (message: unknown) => void };
  }
}

const page = new OrderPage({
  symbol: new URLSearchParams(location.search).get("symbol") ?? "",
  languages: navigator.languages,
  send: (message) => window.webkit.messageHandlers.bridge.postMessage(message),
  wait: (milliseconds) => new Promise((ring) => setTimeout(ring, milliseconds)),
  newOrderId: () => crypto.randomUUID(),
  show,
});
window.bridge = { receive: (message) => page.receive(message) };
listen(page);
void page.start();
