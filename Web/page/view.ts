import type { OrderPage, Place } from "./order-page.ts";
import type { Screen } from "./screen.ts";

/** Copies the screen into the document. */
export function show(_screen: Screen, _focus?: Place): void {}

/** Passes on what the person does. */
export function listen(_page: OrderPage): void {}
