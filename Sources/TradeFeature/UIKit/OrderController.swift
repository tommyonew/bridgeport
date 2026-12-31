#if canImport(UIKit)
import BridgeWeb
import UIKit

/// The order page below a native title bar. What stands here is decided by `OrderScreen`.
final class OrderController: UIViewController {
    private let screen: OrderScreen
    private var shown = OrderScreen.State()
    private let outcome = UILabel(.body)
    private lazy var line = UIStackView(.vertical, [outcome])
    private let place = UIView()
    private lazy var cover = CoverView { [weak self] in self?.screen.tryAgain() }
    private var turns = SheetTurns<OrderSheet>()
    private weak var sheet: SheetController?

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
        line.becomeCard()
        place.fill(with: cover)
        let top = UIStackView(.vertical, [line])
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
        screen.onChange = { [weak self] in self?.update() }
        update()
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
        outcome.text = shown.outcome
        line.isHidden = shown.outcome == nil
        carryOut(turns.want(shown.sheet))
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

// The sheet, one step after the other.
extension OrderController: UIAdaptivePresentationControllerDelegate {
    private func carryOut(_ step: SheetTurns<OrderSheet>.Step?) {
        switch step {
        case .open(let order): open(order)
        case .close(let order): sheet?.dismiss(animated: true) { [self] in isGone(order) }
        case nil: break
        }
    }

    private func open(_ order: OrderSheet) {
        let sheet = SheetController(
            order, confirm: { [screen] in screen.confirm(order) }, cancel: { [screen] in screen.cancel(order) })
        sheet.presentationController?.delegate = self
        self.sheet = sheet
        present(sheet, animated: true) { [self] in carryOut(turns.isOpen(order)) }
    }

    /// Only after a swipe, and not when the app has closed the sheet.
    func presentationControllerDidDismiss(_ controller: UIPresentationController) {
        guard let order = (controller.presentedViewController as? SheetController)?.order else { return }
        isGone(order)
    }

    /// The turns have to know it first. Otherwise the screen, which wants no sheet from now on, would have this one
    /// closed that isn’t there any more.
    private func isGone(_ order: OrderSheet) {
        let next = turns.isGone(order)
        screen.sheetIsGone(order)
        carryOut(next)
    }
}
#endif
