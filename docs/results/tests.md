# Test results

`make verify` on commit `fec9e47`, 2027-01-01, on a Mac mini (M1) with macOS 26.6.2, Xcode 27.3 and Node 26. No warning from the compiler.

| | Tests | Where |
| --- | --- | --- |
| `BridgeContract` | 32 passed | Mac |
| `BridgeHost` | 48 passed | Mac |
| `Markets` | 40 passed | Mac |
| `BridgeWeb` | 55 passed | Mac, with a real `WKWebView` |
| `OrderPage` | 30 passed | Mac, with a real `WKWebView` |
| `TradeFeature` | 54 passed | Mac, some with a real `WKWebView` |
| The page and its side of the bridge | 181 passed | Node |
| Both apps | 17 interface tests passed | iOS Simulator, iPhone 17, iOS 27.3 |

None was skipped. What was done on a real iPhone stands in [the check by hand](../device-check.md).
