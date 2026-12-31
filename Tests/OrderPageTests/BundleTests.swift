import Foundation
import OrderPage
import Testing

/// On iOS these files stand at the top of the bundle. `codesign` takes a folder named `Resources` there for a part of
/// a Mac bundle and refuses to sign, and that would only show on a real iPhone.
@Test func theBundleHoldsNoFolderNamedResources() throws {
    let top = OrderPage.folder.deletingLastPathComponent()
    let names = try FileManager.default.contentsOfDirectory(atPath: top.path)
    #expect(names.contains(OrderPage.folder.lastPathComponent))
    #expect(!names.contains { $0.lowercased() == "resources" })
}
