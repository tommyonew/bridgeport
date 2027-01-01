import TradeFeature
import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    /// One for the whole life of the app, also when its window goes and comes back. It remembers the confirmed orders.
    let trade = TradeApp(
        word: Bundle.main.object(forInfoDictionaryKey: "LocalVersion") as? String ?? "",
        seed: .random(in: .min ... .max), pricesMove: !StartArguments.pricesStandStill, page: StartArguments.page,
        openOutside: { UIApplication.shared.open($0) })

    func applicationDidReceiveMemoryWarning(_ application: UIApplication) {
        trade.memoryIsShort()
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var trade: TradeApp? { (UIApplication.shared.delegate as? AppDelegate)?.trade }

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene, let trade else { return }
        let window = StartArguments.isRehearsal ? RehearsalWindow(windowScene: scene) : UIWindow(windowScene: scene)
        let root = trade.makeRootController()
        window.rootViewController = root
        window.makeKeyAndVisible()
        self.window = window
        if StartArguments.escapesFromSheet { (window as? RehearsalWindow)?.escapeFromTheFirstSheet() }
        if StartArguments.sheetVanishes { (window as? RehearsalWindow)?.takeTheFirstSheetAway() }
        if let count = StartArguments.openingsToTime {
            Task { await TimedOpenings(trade, root).run(count) }
        }
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        trade?.comesToFront()
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        trade?.goesToBackground()
        if StartArguments.pageEndsInBackground { (window as? RehearsalWindow)?.endThePage() }
    }
}
