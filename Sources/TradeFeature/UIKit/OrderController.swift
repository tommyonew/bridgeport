#if canImport(UIKit)
import BridgeWeb
import UIKit

/// The order page below a native title bar. What stands here is decided by `OrderScreen`.
final class OrderController: UIViewController {
    private let screen: OrderScreen
    private var shown = OrderScreen.State()
    private let outcome = OutcomeView()
    private let place = UIView()
    private lazy var cover = CoverView { [weak self] in self?.screen.tryAgain() }
    private weak var sheet: SheetController?
    /// Of the navigation controller, switched off while a sheet is there. They work below it too, and a way back that
    /// begins there leaves the form under the title of the list.
    private var swipesBack: [UIGestureRecognizer] = []

    init(_ screen: OrderScreen) {
        self.screen = screen
        super.init(nibName: nil, bundle: nil)
        title = screen.title
        navigationItem.largeTitleDisplayMode = .never
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        place.fill(with: cover)
        let top = UIStackView(.vertical, [outcome])
        top.isLayoutMarginsRelativeArrangement = true
        top.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 0, trailing: 16)
        let all = UIStackView(.vertical, [top, place])
        all.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(all)
        NSLayoutConstraint.activate([
            all.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            all.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            all.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            all.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        screen.onStep = { [weak self] in self?.carryOut($0) }
        screen.onChange = { [weak self] in self?.update() }
        update()
    }

    /// Comes at the start of the way back, when `viewWillDisappear` doesn’t know yet that it is one.
    override func willMove(toParent parent: UIViewController?) {
        super.willMove(toParent: parent)
        if parent == nil { screen.isLeaving() }
    }

    /// Comes only when the way back was really taken, and not when a swipe from the edge was given up.
    override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)
        if parent == nil { screen.close() }
    }

    private func update() {
        let old = shown
        shown = screen.state
        if shown.page !== old.page, let page = shown.page { show(page) }
        shown.page?.accessibilityElementsHidden = shown.cover != nil
        cover.show(shown.cover)
        outcome.show(shown.outcome)
        tellVoiceOver(since: old)
        if shown.isOver, navigationController?.topViewController === self {
            navigationController?.popViewController(animated: true)
        }
    }

    /// Clear, because a web view is white until its page has drawn something, also in the dark.
    private func show(_ page: UIView) {
        page.isOpaque = false
        page.backgroundColor = .clear
        page.frame = place.bounds
        page.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        place.insertSubview(page, belowSubview: cover)
    }

    /// Leads it to what is new. An order that was placed is more important than a form that opens or doesn't.
    private func tellVoiceOver(since old: OrderScreen.State) {
        if shown.outcome != nil, shown.outcome != old.outcome {
            UIAccessibility.post(notification: .screenChanged, argument: outcome)
        } else if shown.outcome == nil, shown.cover != old.cover {
            UIAccessibility.post(notification: .screenChanged, argument: shown.cover == nil ? shown.page : cover.text)
        }
    }
}

// The sheet, one step after the other. The closures hold this controller, so that the last step is also carried out
// when the person has already left.
extension OrderController: UIAdaptivePresentationControllerDelegate {
    private func carryOut(_ step: SheetTurns<OrderSheet>.Step) {
        switch step {
        case .open(let order): open(order)
        case .close(let order): close(order)
        }
    }

    /// While something else lies over the screen, such as the menu of “Back”, UIKit opens nothing and doesn’t say so.
    /// On the way back it would open the sheet, and take it away again without a word when the way is given up.
    private func open(_ order: OrderSheet) {
        guard let screens = navigationController, screens.topViewController === self,
            screens.transitionCoordinator?.viewController(forKey: .from) !== self
        else { return screen.sheetIsGone(order) }
        let sheet = SheetController(
            order, confirm: { [screen] in screen.confirm(order) }, cancel: { [screen] in screen.cancel(order) },
            isGone: { self.sheetIsGone(order) })
        sheet.presentationController?.delegate = self
        self.sheet = sheet
        switchOffSwipesBack(of: screens)
        present(sheet, animated: true) { self.screen.sheetIsOpen(order) }
        if sheet.presentingViewController == nil { sheetIsGone(order) }
    }

    private func switchOffSwipesBack(of screens: UINavigationController) {
        swipesBack = [screens.interactivePopGestureRecognizer].compactMap { $0 }
        if #available(iOS 26, *) { swipesBack += [screens.interactiveContentPopGestureRecognizer].compactMap { $0 } }
        for swipe in swipesBack { swipe.isEnabled = false }
    }

    /// More than one may report the same sheet. Only the first counts, also when the next sheet is there already.
    private func sheetIsGone(_ order: OrderSheet) {
        if sheet == nil || sheet?.order == order {
            for swipe in swipesBack { swipe.isEnabled = true }
            swipesBack = []
        }
        screen.sheetIsGone(order)
    }

    /// Asks the one below the sheet. The menu of “Back” can lie over the sheet, which would close only that.
    private func close(_ order: OrderSheet) {
        guard let below = sheet?.presentingViewController else { return sheetIsGone(order) }
        below.dismiss(animated: true) { self.sheetIsGone(order) }
    }

    /// Only after a swipe, and not when the app has closed the sheet.
    func presentationControllerDidDismiss(_ controller: UIPresentationController) {
        if let sheet = controller.presentedViewController as? SheetController { sheetIsGone(sheet.order) }
    }
}
#endif
