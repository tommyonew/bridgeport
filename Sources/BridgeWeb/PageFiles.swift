import Foundation

/// Serves the files of the page.
@MainActor
final class PageFiles {
    init(folder: URL) {}

    func answer(to request: URLRequest) -> (status: Int, type: String, content: Data) { (404, "", Data()) }
}
