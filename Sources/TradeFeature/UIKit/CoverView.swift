#if canImport(UIKit)
import UIKit

/// Lies over the page while it opens, and stands in its place when it didn't.
final class CoverView: UIView {
    let text = UILabel(.body)
    private let wheel = UIActivityIndicatorView(style: .medium)
    private let tryAgain: UIButton

    init(tryAgain tap: @escaping () -> Void) {
        tryAgain = UIButton(configuration: .filled(), primaryAction: UIAction { _ in tap() })
        super.init(frame: .zero)
        backgroundColor = .systemGroupedBackground
        text.textAlignment = .center
        let stack = UIStackView(.vertical, spacing: 16, [wheel, text, tryAgain])
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor),
            tryAgain.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func show(_ cover: OrderScreen.Cover?) {
        isHidden = cover == nil
        guard let cover else { return wheel.stopAnimating() }
        text.text = cover.text
        tryAgain.isHidden = cover.tryAgain == nil
        tryAgain.configuration?.title = cover.tryAgain
        cover.tryAgain == nil ? wheel.startAnimating() : wheel.stopAnimating()
    }
}
#endif
