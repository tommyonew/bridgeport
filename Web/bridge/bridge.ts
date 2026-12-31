import { readAnswer, type Answer, type AnswerBodies } from "./answer.ts";
import { BridgeError } from "./error.ts";
import { readEvent, type AppEvent } from "./event.ts";
import { writeRequest, type RequestBodies, type RequestMessage } from "./request.ts";

/** What the bridge needs from the page around it. */
export type Connection = {
  /** Sends a message to the app and comes back with its answer. */
  send: (message: RequestMessage) => Promise<unknown>;
  /** The clock. Comes back after this time. */
  wait: (milliseconds: number) => Promise<void>;
  /** Gets each event that the page knows. */
  onEvent: (event: AppEvent) => void;
};

/** The answer of the app, or `no_answer` when none came that fits. So every other error is a refusal by the app. */
export type Reply<Name extends keyof AnswerBodies> = Answer<Name> | { ok: false; error: "no_answer" };

const noAnswer = { ok: false, error: "no_answer" } as const;
const longestWait = 3_000;

/** The page's end of the bridge. */
export class Bridge {
  readonly #connection: Connection;

  constructor(connection: Connection) {
    this.#connection = connection;
  }

  /** Asks the app. A refusal and no answer at all are replies too. */
  async ask<Name extends keyof RequestBodies>(name: Name, body: RequestBodies[Name]): Promise<Reply<Name>> {
    const reply = this.#send(name, writeRequest(name, body));
    // Here a person decides on the native sheet, and a person may take as long as they like.
    if (name === "order.review") return reply;
    return Promise.race([reply, this.#connection.wait(longestWait).then(() => noAnswer)]);
  }

  /** Takes a message that the app sent without being asked. If it doesn't fit, the error goes back to the app. */
  receive(message: unknown): void {
    let event: AppEvent;
    try {
      event = readEvent(message);
    } catch (error) {
      // The app may learn a new event before the page does.
      if (error instanceof BridgeError && error.reason === "unknown_message") return;
      throw error;
    }
    this.#connection.onEvent(event);
  }

  async #send<Name extends keyof RequestBodies>(name: Name, message: RequestMessage): Promise<Reply<Name>> {
    let answer: unknown;
    try {
      answer = await this.#connection.send(message);
    } catch {
      // No answer will come any more, so waiting for the limit would help nobody. The app may still have got the
      // message: after an `order.review` the page keeps its order number, or it could order twice.
      return noAnswer;
    }
    return readReply(name, answer);
  }
}

/** Nobody can say what the app has done when its answer doesn't fit, so that is no answer and no refusal. */
function readReply<Name extends keyof AnswerBodies>(name: Name, answer: unknown): Reply<Name> {
  try {
    return readAnswer(name, answer);
  } catch (error) {
    if (error instanceof BridgeError) return noAnswer;
    throw error;
  }
}
