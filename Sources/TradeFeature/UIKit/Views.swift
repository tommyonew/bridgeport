#if canImport(UIKit)
import UIKit

extension UILabel {
    /// Follows the text size of the phone, and takes another line rather than being cut off.
    convenience init(_ style: UIFont.TextStyle, _ text: String? = nil) {
        self.init()
        self.text = text
        font = .preferredFont(forTextStyle: style)
        adjustsFontForContentSizeCategory = true
        numberOfLines = 0
    }

    /// For a number: rather a little smaller than with its last digit in the next line, where it would be another one.
    func staysInOneLine() {
        numberOfLines = 1
        adjustsFontSizeToFitWidth = true
        minimumScaleFactor = 0.3
    }
}

extension UIStackView {
    convenience init(_ axis: NSLayoutConstraint.Axis, spacing: CGFloat = 0, _ views: [UIView]) {
        self.init(arrangedSubviews: views)
        self.axis = axis
        self.spacing = spacing
    }

    /// Looks like a card on the page.
    func becomeCard() {
        isLayoutMarginsRelativeArrangement = true
        directionalLayoutMargins = NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
        backgroundColor = .secondarySystemGroupedBackground
        layer.cornerRadius = 12
    }
}

extension UIView {
    /// Adds a view that follows the edges of a guide, or those of this view.
    func fill(with view: UIView, in guide: UILayoutGuide? = nil) {
        view.translatesAutoresizingMaskIntoConstraints = false
        addSubview(view)
        NSLayoutConstraint.activate([
            view.topAnchor.constraint(equalTo: guide?.topAnchor ?? topAnchor),
            view.leadingAnchor.constraint(equalTo: guide?.leadingAnchor ?? leadingAnchor),
            view.trailingAnchor.constraint(equalTo: guide?.trailingAnchor ?? trailingAnchor),
            view.bottomAnchor.constraint(equalTo: guide?.bottomAnchor ?? bottomAnchor),
        ])
    }
}

/// Texts at both sides, or all below each other when they are so large that a line has room for one only.
final class PairView: UIStackView {
    private let left: [UILabel]
    private let right: [UILabel]

    init(_ left: [UILabel], _ right: [UILabel]) {
        self.left = left
        self.right = right
        super.init(frame: .zero)
        for texts in [left, right] { addArrangedSubview(UIStackView(.vertical, spacing: 2, texts)) }
        arrange()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (pair: PairView, _) in pair.arrange() }
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("There is no storyboard.") }

    private func arrange() {
        let isVeryLarge = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        axis = isVeryLarge ? .vertical : .horizontal
        spacing = isVeryLarge ? 2 : 12
        for text in right { text.textAlignment = isVeryLarge ? .natural : .right }
    }
}
#endif
