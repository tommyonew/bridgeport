# The contract

The files in `examples/` are the contract between the order page and the app. The tests in Swift and in TypeScript read the same files, so a change starts here.

Each file holds one message:

| Field | Meaning |
| --- | --- |
| `about` | What the example shows, in one sentence |
| `kind` | `request`: from the page to the app. `answer`: the app answers a request. `event`: from the app to the page. `amount`: one amount as it stands in a message |
| `of` | The name of the message. For an answer, the name of the request that it answers |
| `message` | The message itself |
| `amount`, `format`, `text` | Only for `amount`: the value in a message, how this version of the app writes amounts, and the text that a person sees |
| `error` | Only when the example is not valid: the error that it gives |

The app reads requests and writes answers and events. The page does it the other way round. Both read and write amounts.
