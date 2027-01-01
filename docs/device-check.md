# The check on a real iPhone

The interface tests run in the simulator. This is the part that a person did by hand, with Bridgeport ID. Two checks were left to the simulator, and VoiceOver was not tried.

- **Phone:** iPhone 11, iOS 27.3.1
- **Date:** 2027-01-01
- **Language of the iPhone:** English, so the texts below are the English ones
- **Commit:** 3a9fd92, Release build. C and B were done again with 53e95e3, after a repair. The other checks were not repeated. After that, one check that never applied was taken out of the code, and that version was tested only in the simulator

## Before

Only the first time. Each command starts in the folder of the project.

1. In Xcode, under Settings, Accounts: sign in with an Apple account. A free one is enough.
2. Write a file `Apps/Local.xcconfig` with your own values. Git ignores it.

   ```text
   DEVELOPMENT_TEAM = ABCDE12345
   BUNDLE_ID_PREFIX = com.yourname
   ```

   Xcode shows the id of a team only after it has used it: choose the team under “Signing & Capabilities” of the target `BridgeportID`, then `grep -m 1 DEVELOPMENT_TEAM Apps/Bridgeport.xcodeproj/project.pbxproj`.
3. `(cd Apps && xcodegen generate)`, and open `Apps/Bridgeport.xcodeproj`.
4. Connect the iPhone with a cable, unlock it and trust the Mac. On the iPhone, under Settings, Privacy & Security, turn on Developer Mode. The iPhone starts again.
5. Choose the scheme `BridgeportID`, the iPhone, and press Run. Then the same with `BridgeportTR`. For the timing, set “Build Configuration” to Release in the scheme first.
6. If the iPhone refuses to open the app, trust your account there under Settings, General, VPN & Device Management.

With a free account, the apps stop opening after seven days. Then press Run again.

## Checks

Each row says what has to happen. The last column says what did happen.

| | Do this | This has to happen | Result |
| --- | --- | --- | --- |
| 1 | Open Bridgeport ID and wait. Tap a coin | Prices change about once a second. The order form opens with that coin | passed |
| 2 | Leave the form open and watch its price. Go back and compare it with the list | The price on the page moves too, and it fits the list | passed |
| 3 | Bridgeport ID: a market order. Type a quantity, tap “Review order”, then “Confirm” | The sheet shows side, coin, quantity, price, total and the notice. Then the page says “Order confirmed.” | passed. 1,5 at Rp2.164 gave a total of Rp3.246 |
| 4 | Bridgeport TR: open a coin. Then a limit order, confirmed | No market order is offered. The limit order is confirmed | **Not done on the iPhone.** In the simulator, `test_limitOrderInTheTurkishVersion` does exactly this and passes |
| 5 | Open the sheet and tap “Cancel”. Open it again and swipe it down | The page says “Cancelled. This order was not placed.” both times | passed |
| 6 | Tap “Review order” twice, as fast as possible | One sheet opens. After it is closed, no second one comes | passed |
| 7 | With the sheet open, go to the Home Screen, wait 10 seconds and come back | The sheet still shows the same order, and it can be confirmed or cancelled | passed |
| 8 | Type `1,25`, then `1.250` | `1,25` is understood. `1.250` is refused, with the two ways to write it | `1,25` is understood, `1,250` and `1.350` are refused. The number keypad of this iPhone has only a comma |
| 9 | Turn on VoiceOver. Go from the list to a confirmed order, without looking | Everything that is needed is read aloud and can be reached | **Not done.** The simulator shows only that each element has a label and a value, with Apple’s accessibility audit. Nobody has listened to it |
| 10 | Set the largest text size, light and then dark. Look at the list, the form and the sheet | Nothing is cut off or unreadable, and every button can be reached | **Not done on the iPhone.** In the simulator, `test_everyScreenPassesTheAccessibilityAuditWithTheLargestText` passes for both apps, and nothing is cut off on its pictures |
| 11 | The 40 timed openings | The times are saved in `docs/results/` | passed: [all 40 times](results/opening-times-iphone-11.txt) |

Three more looks, because the simulator left a question there:

| | Do this | The question | Result |
| --- | --- | --- | --- |
| A | Tap a coin, go to the Home Screen at once, and come back after 10 seconds | Does the form open, or is there “The order form didn’t open.” with “Try again”? | The form opens |
| B | Tap into a field that is already filled | Where does the cursor stand? In the simulator, it stands at the start | At the start here too in 3a9fd92. **Changed in 53e95e3:** it stands at the end |
| C | Tap “Review order” and swipe back from the left edge at the same moment, ten times | Is there ever an order, or a sheet that can’t be left? | Failed in 3a9fd92: the sheet went away, but the page kept waiting for the answer. **Repaired, and passed in 53e95e3** |

## How the times are measured

From the tap on a coin until the form is drawn and can be used. The app taps by itself, 40 times, with two seconds of rest in between. Every other time, a web view has been prepared in advance. All 40 times are saved, not only the median.

```bash
xcrun devicectl device process launch --device <your iPhone> <your prefix>.bridgeport.id -timeOpenings 40
```

The iPhone stays unlocked with the app in front. At the end, the times stand on its screen and in `Documents/opening-times.txt` of the app.
