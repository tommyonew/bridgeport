import UIKit
import WebKit

/// Does what an interface test can’t do from outside. `StartArguments` says when.
final class RehearsalWindow: UIWindow {
    private var isDone = false

    /// The order comes while a finger lies on “Back”. A test has only one finger, and it can’t tap in between.
    override func sendEvent(_ event: UIEvent) {
        if let wait = StartArguments.reviewAfterTouch, !isDone, event.allTouches?.contains(where: isOnTheBar) == true {
            isDone = true
            rehearse {
                try await Task.sleep(for: .milliseconds(wait))
                _ = try await self.page(in: self)?.evaluateJavaScript("document.getElementById('review').click()")
                try await self.watchTheWayBack()
            }
        }
        super.sendEvent(event)
        if StartArguments.choosesRowTwice, let touch = event.allTouches?.first, touch.phase == .ended {
            chooseTwice(under: touch)
        }
    }

    /// A rehearsal that fails ends the app, so that its test fails too, and doesn’t pass without having shown anything.
    private func rehearse(_ act: @escaping () async throws -> Void) {
        Task {
            do { try await act() } catch { preconditionFailure("The rehearsal failed: \(error)") }
        }
    }

    /// The sheet has to close when the way back starts. At its end, half a second later, a tap on “Confirm” would have
    /// placed an order over the list.
    private func watchTheWayBack() async throws {
        guard let screens = rootViewController as? UINavigationController else { return }
        while screens.viewControllers.count > 1 || screens.presentedViewController == nil {
            try await Task.sleep(for: .milliseconds(10))
        }
        try await Task.sleep(for: .milliseconds(250))
        precondition(screens.presentedViewController?.isBeingDismissed != false, "The sheet stays over the list")
    }

    /// Two quick taps on a row. Those of an interface test are too slow for this. Without its guard, the list throws
    /// the first form away and opens another one, which looks the same a moment later. So the app has to say it.
    private func chooseTwice(under touch: UITouch) {
        guard let screens = rootViewController as? UINavigationController,
            let list = screens.viewControllers.first?.view as? UITableView,
            let place = list.indexPathForRow(at: touch.location(in: list))
        else { return }
        list.delegate?.tableView?(list, didSelectRowAt: place)
        let form = screens.topViewController
        list.delegate?.tableView?(list, didSelectRowAt: place)
        precondition(form !== screens.viewControllers.first, "The first tap opens no form")
        precondition(form === screens.topViewController, "The second tap opens another form")
    }

    /// Two fingers that draw a Z, once and on the first sheet. VoiceOver can’t be told to do that.
    func escapeFromTheFirstSheet() {
        onTheFirstSheet { _ = $0.accessibilityPerformEscape() }
    }

    /// The one that closes it has no part in the order, and nobody hears of it.
    func takeTheFirstSheetAway() {
        onTheFirstSheet { $0.presentingViewController?.dismiss(animated: true) }
    }

    private func onTheFirstSheet(_ act: @escaping (UIViewController) -> Void) {
        rehearse {
            while true {
                try await Task.sleep(for: .milliseconds(500))
                guard let sheet = self.rootViewController?.presentedViewController, !sheet.isBeingPresented
                else { continue }
                return act(sheet)
            }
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
