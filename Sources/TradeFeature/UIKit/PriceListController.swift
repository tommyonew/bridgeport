#if canImport(UIKit)
import BridgeContract
import Markets
import UIKit

extension TradeApp {
    /// The first screen, for the window of the app.
    public func makeRootController() -> UINavigationController {
        let root = UINavigationController(rootViewController: PriceListController(self))
        root.navigationBar.prefersLargeTitles = true
        return root
    }
}

/// The list of the prices. A tap on a coin opens its order form.
final class PriceListController: UITableViewController {
    private let app: TradeApp
    /// What the rows show now. The list of the app may be ahead of it while another screen covers this one.
    private var shown: PriceList
    private lazy var source = UITableViewDiffableDataSource<Int, Symbol>(tableView: tableView) {
        [weak self] table, place, symbol in
        let cell = table.dequeueReusableCell(withIdentifier: PriceCell.name, for: place)
        if let row = self?.shown.rows.first(where: { $0.symbol == symbol }) { (cell as? PriceCell)?.show(row) }
        return cell
    }

    init(_ app: TradeApp) {
        self.app = app
        shown = app.list
        super.init(style: .insetGrouped)
        title = app.wording(.prices)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(PriceCell.self, forCellReuseIdentifier: PriceCell.name)
        var coins = NSDiffableDataSourceSnapshot<Int, Symbol>()
        coins.appendSections([0])
        coins.appendItems(shown.rows.map(\.symbol))
        source.apply(coins, animatingDifferences: false)
        app.onListChange = { [weak self] in
            if self?.view.window != nil { self?.update() }
        }
    }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        update()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        app.listIsShown()
    }

    private func update() {
        let changes = app.list.changes(since: shown)
        shown = app.list
        var coins = source.snapshot()
        coins.reconfigureItems(changes)
        source.apply(coins, animatingDifferences: false)
    }

    /// While the next screen is still on its way, a second tap would throw its form away and open another one.
    override func tableView(_ tableView: UITableView, didSelectRowAt place: IndexPath) {
        tableView.deselectRow(at: place, animated: true)
        guard navigationController?.topViewController === self, let symbol = source.itemIdentifier(for: place)
        else { return }
        navigationController?.pushViewController(OrderController(app.open(symbol)), animated: true)
    }
}

final class PriceCell: UITableViewCell {
    static let name = "price"
    private let coin = UILabel(.headline)
    private let symbol = UILabel(.subheadline)
    private let price = UILabel(.headline)
    private let change = UILabel(.subheadline)

    override init(style: CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        price.staysInOneLine()
        contentView.fill(with: PairView([coin, symbol], [price, change]), in: contentView.layoutMarginsGuide)
        isAccessibilityElement = true
        accessibilityTraits = [.button, .updatesFrequently]
        arrange()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cell: PriceCell, _) in cell.arrange() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    /// With a very large text, a price above a million needs the place of the arrow too.
    private func arrange() {
        let isVeryLarge = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        accessoryType = isVeryLarge ? .none : .disclosureIndicator
    }

    func show(_ row: PriceRow) {
        coin.text = row.name
        symbol.text = row.symbol.rawValue
        price.text = row.price
        change.text = row.change
        accessibilityLabel = row.spokenName
        accessibilityValue = row.spokenPrice
    }
}
#endif
