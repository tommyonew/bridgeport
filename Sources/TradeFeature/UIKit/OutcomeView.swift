#if canImport(UIKit)
import UIKit

/// What became of an order. VoiceOver reads it as one thing.
final class OutcomeView: UIStackView {
    init() {
        super.init(frame: .zero)
        axis = .vertical
        becomeCard()
        isAccessibilityElement = true
        accessibilityTraits = .staticText
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("There is no storyboard.") }

    /// The first line says what happened, and may need two. Each line after it holds a number, which has to stay whole.
    func show(_ outcome: String?) {
        isHidden = outcome == nil
        guard outcome != accessibilityLabel else { return }
        accessibilityLabel = outcome
        for old in arrangedSubviews { old.removeFromSuperview() }
        for (place, words) in (outcome ?? "").components(separatedBy: "\n").enumerated() {
            let line = UILabel(.body, words)
            if place > 0 { line.staysInOneLine() }
            addArrangedSubview(line)
        }
    }
}
#endif
