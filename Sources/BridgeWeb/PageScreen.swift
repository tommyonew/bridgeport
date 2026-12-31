import BridgeHost

#if canImport(UIKit)
import UIKit

public typealias NativeView = UIView
#else
import AppKit

public typealias NativeView = NSView
#endif

/// The screen around the page. It is told what to do and decides nothing itself.
@MainActor
public protocol PageScreen: AnyObject {
    /// A visit starts: the first one, one after “Try again”, or one because the page was loaded again. The view of the
    /// visit before is already gone. The page in this one can't be used before `pageIsReady`.
    func show(_ page: NativeView)
    /// The page has drawn its form, so a placeholder can go. Or it had a second for that, because without a visible
    /// window it never draws. Comes at most once in each visit.
    func pageIsReady()
    /// The answer comes from `confirm` or `cancel` of `BridgedPage`.
    func openSheet(_ review: Review)
    /// The page that asked is gone. There is no order, and nothing is left to answer.
    func closeSheet()
    /// The page is gone, and its view too.
    func pageEnded(_ ending: Ending)
}
