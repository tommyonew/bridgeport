import UIKit
import WebKit

/// Does what an interface test can’t do from outside. `StartArguments` says when.
final class RehearsalWindow: UIWindow {
    private var isDone = false

    /// The order comes while a finger lies on “Back”. A test has only one finger, and it can’t tap in between.
    override func sendEvent(_ event: UIEvent) {
        if let wait = StartArguments.reviewAfterTouch, !isDone, event.allTouches?.contains(where: isOnTheBar) == true {
            isDone = true
            Task {
                try await Task.sleep(for: .milliseconds(wait))
                _ = try await page(in: self)?.evaluateJavaScript("document.getElementById('review').click()")
            }
        }
        super.sendEvent(event)
    }

    /// Two fingers that draw a Z, once and on the first sheet. VoiceOver can’t be told to do that.
    func escapeFromTheFirstSheet() async throws {
        while true {
            try await Task.sleep(for: .milliseconds(500))
            guard let sheet = rootViewController?.presentedViewController, !sheet.isBeingPresented else { continue }
            _ = sheet.accessibilityPerformEscape()
            return
        }
    }

    func endThePage() {
        guard let page = page(in: self) else { return }
        page.navigationDelegate?.webViewWebContentProcessDidTerminate?(page)
    }

    private func isOnTheBar(_ touch: UITouch) -> Bool {
        guard touch.phase == .began, let bar = (rootViewController as? UINavigationController)?.navigationBar
        else { return false }
        return bar.bounds.contains(touch.location(in: bar))
    }

    private func page(in view: UIView) -> WKWebView? {
        view as? WKWebView ?? view.subviews.lazy.compactMap { self.page(in: $0) }.first
    }
}
