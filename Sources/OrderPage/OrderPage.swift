import Foundation

/// The order page as files. `make page` builds them from `Web/page`.
public enum OrderPage {
    /// Holds `index.html` with its style, and the scripts in two folders.
    public static let folder = (Bundle.module.resourceURL ?? Bundle.module.bundleURL).appending(path: "Resources")
}
