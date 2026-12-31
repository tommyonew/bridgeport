import Foundation
import Testing

@testable import BridgeWeb

/// Without a web view, because the browser already tidies up most of these addresses.
@MainActor @Suite(.timeLimit(.minutes(1)))
struct PageFilesTests {
    @Test(arguments: [
        ["index.html", "text/html"], ["page.css", "text/css"], ["page/main.js", "text/javascript"],
        ["bridge/index.js", "text/javascript"], ["index.html?symbol=KOI", "text/html"],
    ])
    func eachFileIsServedWithItsType(file: [String]) throws {
        let folder = try PageFolder()
        let answer = PageFiles(folder: folder.url).answer(to: try request("bridge-page://order/\(file[0])"))
        #expect(answer.status == 200)
        #expect(answer.type == file[1])
        let path = try #require(file[0].split(separator: "?").first)
        #expect(answer.content == (try Data(contentsOf: folder.url.appending(path: path))))
    }

    @Test(arguments: [
        "bridge-page://order/missing.js", "bridge-page://order/", "bridge-page://order/page",
        "bridge-page://order/notes.txt", "bridge-page://order/../secret.js",
        "bridge-page://order/page/../../secret.js", "bridge-page://order/%2e%2e/secret.js",
        "bridge-page://order/..%2fsecret.js", "bridge-page://order/page%2fmain.js", "bridge-page://order//page.css",
        "bridge-page://order/.hidden.js", "bridge-page://order/page/main.js%00.css", "bridge-page://order/link.js",
        "bridge-page://order/linked/secret.js", "bridge-page://other/index.html", "bridge-page://order:80/index.html",
        "https://order/index.html", "file:///index.html",
    ])
    func whatIsNotPartOfThePageIsNotFound(address: String) throws {
        let outside = try PageFolder()
        try outside.write("secret", to: "secret.js")
        let folder = try PageFolder()
        try folder.write("notes", to: "notes.txt")
        try folder.write("hidden", to: ".hidden.js")
        let files = FileManager.default
        let secret = outside.url.appending(path: "secret.js")
        try files.createSymbolicLink(at: folder.url.appending(path: "link.js"), withDestinationURL: secret)
        try files.createSymbolicLink(at: folder.url.appending(path: "linked"), withDestinationURL: outside.url)
        // The neighbour of the folder, for the addresses with `..`.
        let page = PageFiles(folder: folder.url.appending(path: "page"))
        try folder.write("secret", to: "secret.js")
        for served in [PageFiles(folder: folder.url), page] {
            let answer = served.answer(to: try request(address))
            #expect(answer.status == 404)
            #expect(answer.content.isEmpty)
        }
    }

    @Test(arguments: ["POST", "HEAD", "PUT"])
    func onlyGetIsAnswered(method: String) throws {
        let folder = try PageFolder()
        var request = try request("bridge-page://order/index.html")
        request.httpMethod = method
        let answer = PageFiles(folder: folder.url).answer(to: request)
        #expect(answer.status == 405)
        #expect(answer.content.isEmpty)
    }

    private func request(_ address: String) throws -> URLRequest {
        URLRequest(url: try #require(URL(string: address)))
    }
}
