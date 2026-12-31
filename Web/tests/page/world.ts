import { setImmediate } from "node:timers/promises";
import type { FormScreen, Screen } from "../../page/screen.ts";
import { OrderPage, type Place } from "../../page/order-page.ts";
import { examples } from "../bridge/examples.ts";

type Message = { name: string; body: Record<string, string> };

/** The app, the clock and the document around the page. Nothing answers and no time passes unless a test says so. */
export class World {
  #now = 0;
  #orderIds = 0;
  #alarms: { at: number; ring: () => void }[] = [];
  #questions: { answer: (message: unknown) => void; fail: (error: Error) => void }[] = [];

  readonly messages: Message[] = [];
  screen: Screen | undefined;
  focus: Place | undefined;
  readonly page: OrderPage;

  constructor(languages: string[] = ["en"]) {
    this.page = new OrderPage({
      symbol: "KOI",
      languages,
      send: (message) => {
        this.messages.push(message);
        return new Promise((answer, fail) => this.#questions.push({ answer, fail }));
      },
      wait: (milliseconds) => new Promise((ring) => this.#alarms.push({ at: this.#now + milliseconds, ring })),
      newOrderId: () => orderId(this.#orderIds += 1),
      show: (screen, focus) => {
        this.screen = screen;
        this.focus = focus;
      },
    });
  }

  /** A page whose form is open, with this answer to `session.start`. */
  static async open(session = "answer-session-start"): Promise<World> {
    const world = new World();
    void world.page.start();
    await world.answer(exampleMessage(session));
    return world;
  }

  get form(): Partial<FormScreen> {
    return this.screen?.form ?? {};
  }

  /** Answers the oldest question that is still open, or a later one. */
  async answer(message: unknown, place = 0): Promise<void> {
    this.#questions.splice(place, 1)[0]?.answer(message);
    await setImmediate();
  }

  async fail(): Promise<void> {
    this.#questions.shift()?.fail(new Error("The app is gone."));
    await setImmediate();
  }

  async move(milliseconds: number): Promise<void> {
    this.#now += milliseconds;
    for (const { at, ring } of this.#alarms) if (at <= this.#now) ring();
    await setImmediate();
  }

  /** The bodies of all messages of this name. */
  sent(name: string): Message["body"][] {
    return this.messages.filter((message) => message.name === name).map((message) => message.body);
  }
}

export function orderId(count: number): string {
  return `00000000-0000-4000-8000-${String(count).padStart(12, "0")}`;
}

export function exampleMessage(file: string): unknown {
  const example = [...examples("answer"), ...examples("event")].find((candidate) => candidate.file === file);
  if (example === undefined) throw new Error(`There is no example ${file}.`);
  return example.message;
}

export function refusal(error: string): unknown {
  return { v: 1, ok: false, error };
}
