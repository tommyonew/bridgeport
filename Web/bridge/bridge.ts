import type { Answer, AnswerBodies } from "./answer.ts";
import type { AppEvent } from "./event.ts";
import type { RequestBodies, RequestMessage } from "./request.ts";

/** What the bridge needs from the page around it. */
export type Connection = {
  /** Sends a message to the app and comes back with its answer. */
  send: (message: RequestMessage) => Promise<unknown>;
  /** The clock. Comes back after this time. */
  wait: (milliseconds: number) => Promise<void>;
  /** Gets each event that the page knows. */
  onEvent: (event: AppEvent) => void;
};

/** The answer of the app, or `no_answer` when none came. */
export type Reply<Name extends keyof AnswerBodies> = Answer<Name> | { ok: false; error: "no_answer" };

/** The page's end of the bridge. */
export class Bridge {
  constructor(_connection: Connection) {}

  async ask<Name extends keyof RequestBodies>(_name: Name, _body: RequestBodies[Name]): Promise<Reply<Name>> {
    return undefined as never;
  }

  receive(_message: unknown): void {}
}
