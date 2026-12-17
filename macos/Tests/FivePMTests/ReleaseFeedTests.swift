#if Updater
import Foundation
import Testing
@testable import FivePM

@Test func newestFeedIsThatOfTheFirstReleaseWithOne() {
    func release(_ tag: String, _ files: String...) -> String {
        let assets = files.map { #"{"name": "\#($0)", "browser_download_url": "https://example.com/\#(tag)/\#($0)"}"# }
        return #"{"tag_name": "\#(tag)", "assets": [\#(assets.joined(separator: ","))]}"#
    }
    let releases = [
        release("v2.0.0-beta.3"), release("v2.0.0-beta.2", "latest.json", "appcast.xml"),
        release("v2.0.0-beta.1", "appcast.xml"), release("v1.4.3", "latest.json"),
    ]
    #expect(
        ReleaseFeed.newest(in: Data("[\(releases.joined(separator: ","))]".utf8))
            == "https://example.com/v2.0.0-beta.2/appcast.xml")
    #expect(ReleaseFeed.newest(in: Data(#"{"message": "API rate limit exceeded"}"#.utf8)) == nil)
}
#endif
