import { readAnswer,                                } from "./answer.js";
import { BridgeError } from "./error.js";
import { readEvent,               } from "./event.js";
import { writeRequest,                                         } from "./request.js";

/** What the bridge needs from the page around it. */









/** The answer of the app, or `no_answer` when none came. */


const noAnswer = { ok: false, error: "no_answer" }         ;
const longestWait = 3_000;

/** The page's end of the bridge. */
export class Bridge {
           #connection            ;

  constructor(connection            ) {
    this.#connection = connection;
  }

  /** Asks the app. A refusal, an answer that doesn't fit and no answer at all are replies too, and say why. */
  async ask                                  (name      , body                     )                       {
    const reply = this.#send(name, writeRequest(name, body));
    // Here a person decides on the native sheet, and a person may take as long as they like.
    if (name === "order.review") return reply;
    return Promise.race([reply, this.#connection.wait(longestWait).then(() => noAnswer)]);
  }

  /** Takes a message that the app sent without being asked. If it doesn't fit, the error goes back to the app. */
  receive(message         )       {
    let event          ;
    try {
      event = readEvent(message);
    } catch (error) {
      // The app may learn a new event before the page does.
      if (error instanceof BridgeError && error.reason === "unknown_message") return;
      throw error;
    }
    this.#connection.onEvent(event);
  }

  async #send                                  (name      , message                )                       {
    let answer         ;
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

function readReply                                 (name      , answer         )               {
  try {
    return readAnswer(name, answer);
  } catch (error) {
    if (error instanceof BridgeError) return { ok: false, error: error.reason };
    throw error;
  }
}
