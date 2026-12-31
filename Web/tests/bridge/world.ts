import { setImmediate } from "node:timers/promises";
import { Bridge, type AppEvent } from "../../bridge/index.ts";

/** The app and the clock around a bridge. The app answers and the time moves only when the test says so. */
export class World {
  #now = 0;
  #alarms: { at: number; ring: () => void }[] = [];
  #answer: (message: unknown) => void = () => {};
  #fail: (error: Error) => void = () => {};

  readonly messages: unknown[] = [];
  readonly events: AppEvent[] = [];
  readonly bridge = new Bridge({
    send: (message) => {
      this.messages.push(message);
      return new Promise((resolve, reject) => {
        this.#answer = resolve;
        this.#fail = reject;
      });
    },
    wait: (milliseconds) => new Promise((ring) => this.#alarms.push({ at: this.#now + milliseconds, ring })),
    onEvent: (event) => this.events.push(event),
  });

  async answer(message: unknown): Promise<void> {
    this.#answer(message);
    await setImmediate();
  }

  async fail(): Promise<void> {
    this.#fail(new Error("The app is gone."));
    await setImmediate();
  }

  async move(milliseconds: number): Promise<void> {
    this.#now += milliseconds;
    for (const { at, ring } of this.#alarms) if (at <= this.#now) ring();
    await setImmediate();
  }
}

/** Holds what a promise has given so far, so that a test can see that it still waits. */
export function watch<Value>(promise: Promise<Value>): { values: Value[] } {
  const values: Value[] = [];
  void promise.then((value) => values.push(value));
  return { values };
}
