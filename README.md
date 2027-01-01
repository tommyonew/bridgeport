# Bridgeport

An iPhone app in UIKit whose order form is a web page, and the bridge between the two. The page may ask for anything, but the app decides: **no order exists that a person didn’t confirm on the native sheet.**

<img src="docs/pictures/bridgeport.gif" width="280" alt="Moving picture: a price list, a tap on a coin, the order form, the native sheet with the order, the confirmation, and back to the prices">

The Indonesian version in English, in the iOS Simulator.

- A native list shows six coins with moving prices. A tap opens the order form, a web page inside the app.
- “Review order” on the page opens a native sheet. It shows the order as the app read and checked it, with the app’s own price (or your limit price) and a total that the app worked out. Only there can the order be confirmed.
- One codebase gives two versions of the app, Indonesia and Turkey. They differ only in settings: language, currency, number format, order types and the notice before an order.

| Indonesia | Turkey |
| --- | --- |
| <img src="docs/pictures/indonesia-sheet.png" width="240" alt="The sheet of the Indonesian version: 1,5 KOI at Rp10.450, total Rp15.675"> | <img src="docs/pictures/turkey-sheet.png" width="240" alt="The sheet of the Turkish version: 10 KOI at ₺26,50, total ₺265,00, with a second notice"> |

It is a personal project, built with Claude Code. **Nothing is traded:** the coins and prices are made up, and an order goes nowhere. If a real coin has the same name as one of these, that is chance. It copies no brand, product or app.

## What is proven, and what is not

| | |
| --- | --- |
| Rules, contract and web view | [259 tests in Swift](docs/results/tests.md) on the Mac, those of the web view with a real `WKWebView`, and 181 tests in TypeScript |
| Both apps | [17 interface tests](docs/results/tests.md) in the iOS Simulator, with Apple’s accessibility audit in light and dark, at normal and at the largest text size |
| On a real iPhone | [Mostly checked by hand](docs/device-check.md) on an iPhone 11, the Indonesian version only. Two checks were left to the simulator. The check on the iPhone found a fault the simulator had not shown: after a swipe back at the wrong moment, the page waited for an answer for good. It is repaired, and the swipe was tried again on the iPhone. The other checks were not repeated after that |
| Time to open the form | On the iPhone 11, [20 openings each](docs/results/opening-times-iphone-11.txt): median 111 ms with a web view prepared in advance (slowest 162 ms), 188 ms without (slowest 591 ms, the first form after the start) |

What it doesn’t do, and what nobody has checked:

- There is no server, no account and no real price. The page comes with the app, so the traps of a page from the internet, such as an old page in a new app, aren’t solved here.
- **Nobody who speaks Turkish has checked the Turkish texts.** The Indonesian ones were read by a person who speaks the language.
- The differences between the two versions are made up to show the principle. They are not legal advice.
- The security policy keeps the page from loading anything from the internet, but it doesn’t stop WebRTC. WebKit ignores the setting for that (tried on macOS), so it was left out. Only the app’s own scripts run there.
- Nobody has listened to VoiceOver on a real iPhone. Apple’s accessibility audit runs in the simulator on the list, the form, the sheet and the message when the form doesn’t open. It checks labels and contrast, but not how it feels to use.
- Orders live in memory. They are gone when the app is closed.

## Run it

You need a Mac with Xcode 27 (built with 27.3, older ones were not tried), a simulator named “iPhone 17” for the interface tests, Node 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install node xcodegen`).

```bash
npm ci --prefix Web   # only the TypeScript compiler, to check the types
make test             # tests in Swift and TypeScript, no simulator
make app              # both apps and their interface tests in the simulator
make verify           # both of the above
```

Only to see the apps: `(cd Apps && xcodegen generate)`, open `Apps/Bridgeport.xcodeproj`, choose `BridgeportID` or `BridgeportTR` and run it on iOS 18 or later (tried only on iOS 27.3). The built page is in the repository. After a change in `Web/`, run `make page` first. For a real iPhone, [the check by hand](docs/device-check.md) begins with the steps. A free Apple account is enough.

## How it works

```mermaid
graph TD
    Apps[Apps: Indonesia and Turkey] --> TradeFeature
    TradeFeature --> BridgeWeb
    TradeFeature --> BridgeHost
    TradeFeature --> Markets
    TradeFeature --> OrderPage
    TradeFeature --> BridgeContract
    BridgeWeb --> BridgeHost
    BridgeWeb --> BridgeContract
    BridgeHost --> BridgeContract
    Markets --> BridgeContract
    Web[Web: TypeScript] -. make page .-> OrderPage
    Examples[Contract/examples] -. tests .-> BridgeContract
    Examples -. tests .-> Web
```

| Module | What it does |
| --- | --- |
| `BridgeContract` | Reads and writes the messages. What doesn’t fit is refused, never guessed |
| `BridgeHost` | The rules, as plain values without a clock or a web view: visits, one sheet at a time, each order at most once |
| `BridgeWeb` | The only module that imports WebKit: serves the page, passes messages on, ends and restarts a page |
| `Markets` | The only module that knows a country |
| `OrderPage` | The built page |
| `TradeFeature` | List, form and sheet in UIKit |

### The messages

The page sends `{ "v": 1, "name": "price.read", "body": { "symbol": "KOI" } }` and gets an answer.

| From the page | What it asks | Answer |
| --- | --- | --- |
| `session.start` | May I start, for this coin? | Language, number format, order types, price |
| `price.read` | What does it cost now? | Symbol and price |
| `order.review` | Please show this order to the person | `confirmed` with the total, or `cancelled` |
| `page.close` | I am done | Nothing |

The app sends two events: `price.changed` and `app.active`.

Each message is checked in this order: address, main frame, contract, allowed here. The first that fails gives the answer, so a stranger learns nothing about the rest.

| Error | When |
| --- | --- |
| `not_allowed` | Another address, or not the main frame |
| `bad_version` | The version of the message isn’t 1 |
| `unknown_message` | There is no such message |
| `bad_body` | A field is missing, unknown, of the wrong type or out of range, there is no such coin, or a confirmed order number comes with another order |
| `not_available` | The message is right, but this version of the app doesn’t offer it, such as a market order in Turkey |
| `busy` | A sheet is already open |

The 95 files in [`Contract/examples`](Contract/examples) are the contract. The tests in Swift and in TypeScript read the same files, so the two sides can’t drift apart without a red test.

### What was hard

- **A page can die.** Each load is a new visit. Answers, events and an open sheet of an older visit are dropped, so a page that reloads at the wrong moment leaves no unconfirmed order behind.
- **Did my order go through?** If the page gets no clear answer, it keeps the order number. If the order was confirmed, reviewing the same order again gives the same answer, and never a second order. If not, the sheet opens again.
- **Money is never a floating-point number.** It is text in a message, `Decimal` in Swift and `BigInt` in TypeScript.
- **`1.250` is 1250 in Jakarta and 1.25 in London.** The form refuses it and shows both ways to write it.
- **“Back” while the sheet opens.** A finger on “Back” at that moment could leave a sheet over the list. Now the way back cancels the order.

## How it was built

With Claude Code, in nine slices. The rule for each slice with code: first a failing test, then the code, and then a review by another agent that had built none of it and tried to break it. The history mostly shows both steps as separate commits, `test(S03)` and then `feat(S03)`. One exception: the first steps of S07 were put into this order after the code existed, each with a real failing run.

Nine reviews failed. Their findings were repaired, or accepted as small, before the merge.

## Licence

[MIT](LICENSE). You may use, change and share the code, as long as the copyright notice stays with it.
