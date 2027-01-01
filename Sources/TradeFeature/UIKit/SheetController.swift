#if canImport(UIKit)
import UIKit

/// The native sheet. It is as high as its content, and scrolls when that is higher than the screen.
final class SheetController: UIViewController {
    let order: OrderSheet
    private let confirm: () -> Void
    private let cancel: () -> Void
    private let isGone: () -> Void
    private lazy var content = UIStackView(.vertical, spacing: 16, makeContent())

    init(
        _ order: OrderSheet, confirm: @escaping () -> Void, cancel: @escaping () -> Void,
        isGone: @escaping () -> Void
    ) {
        self.order = order
        self.confirm = confirm
        self.cancel = cancel
        self.isGone = isGone
        super.init(nibName: nil, bundle: nil)
        sheetPresentationController?.prefersGrabberVisible = true
        sheetPresentationController?.detents = [
            .custom { [weak self] context in min(self?.height ?? 0, context.maximumDetentValue) }
        ]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        // In a sheet, iOS makes the background colours of the system translucent, and the page’s blue button would
        // shine through behind a line. A colour that is worked out here stays as it is.
        view.backgroundColor = UIColor { UIColor.systemGroupedBackground.resolvedColor(with: $0) }
        content.isLayoutMarginsRelativeArrangement = true
        content.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 28, leading: 16, bottom: 16, trailing: 16)
        let scroll = UIScrollView()
        scroll.fill(with: content, in: scroll.contentLayoutGuide)
        content.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor).isActive = true
        view.fill(with: scroll)
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (sheet: SheetController, _) in
            sheet.sheetPresentationController?.invalidateDetents()
        }
    }

    /// UIKit tells nobody else when it takes the sheet away by itself. The report waits for the end of this step,
    /// because the next sheet can’t open before.
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        guard isBeingDismissed || presentingViewController == nil else { return }
        Task { [isGone] in isGone() }
    }

    /// Two fingers that draw a Z are the way out for VoiceOver.
    override func accessibilityPerformEscape() -> Bool {
        cancel()
        return true
    }

    private var height: CGFloat {
        loadViewIfNeeded()
        let size = CGSize(width: view.bounds.width, height: 0)
        return content.systemLayoutSizeFitting(
            size, withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height
    }

    private func makeContent() -> [UIView] {
        let title = UILabel(.title2, order.content.title)
        title.accessibilityTraits = .header
        let lines = UIStackView(.vertical, spacing: 12, order.content.lines.map(makeLine))
        lines.becomeCard()
        let notices = order.content.notices.map { UILabel(.subheadline, $0) }
        return [title, lines] + notices + [
            makeButton(order.content.confirm, .filled(), confirm), makeButton(order.content.cancel, .gray(), cancel),
        ]
    }

    /// One thing for VoiceOver, so nobody has to find the value that belongs to a label. It says what can be seen.
    private func makeLine(_ line: SheetContent.Line) -> UIView {
        let label = UILabel(.body, line.label), value = UILabel(.headline, line.value)
        value.staysInOneLine()
        let pair = PairView([label], [value])
        pair.isAccessibilityElement = true
        pair.accessibilityTraits = .staticText
        pair.accessibilityLabel = label.text
        pair.accessibilityValue = value.text
        return pair
    }

    private func makeButton(_ title: String, _ look: UIButton.Configuration, _ tap: @escaping () -> Void) -> UIButton {
        var look = look
        look.title = title
        look.buttonSize = .large
        return UIButton(configuration: look, primaryAction: UIAction { _ in tap() })
    }
}
#endif
