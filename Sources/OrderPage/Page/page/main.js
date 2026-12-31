import { OrderPage } from "./order-page.js";
import { listen, show } from "./view.js";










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
