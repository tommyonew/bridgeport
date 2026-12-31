import Foundation
import Markets
import Testing

/// The target of an app holds a word and a language, and no compiler looks at them. A wrong word stops the app at its
/// start, and iOS offers only the languages that a target names.
@Test func eachTargetNamesAVersionAndItsLanguage() throws {
    let repository = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent()
    let project = try String(contentsOf: repository.appending(path: "Apps/project.yml"), encoding: .utf8)
    let targets = project.matches(of: /LOCAL_VERSION: (\w+)\s+LOCAL_LANGUAGE: (\w+)/)
    #expect(targets.map(\.1) == ["indonesia", "turkey"])
    for target in targets {
        let version = try #require(LocalVersion.named(String(target.1)))
        #expect(version.languages.map(\.rawValue) == [String(target.2), "en"])
    }
}
