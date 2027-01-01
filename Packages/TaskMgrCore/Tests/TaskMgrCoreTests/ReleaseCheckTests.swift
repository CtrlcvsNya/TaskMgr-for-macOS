import Foundation
import XCTest
@testable import TaskMgrCore

final class ReleaseCheckTests: XCTestCase {
    private let prefix = "https://github.com/CtrlcvsNya/TaskMgr-for-macOS/releases/tag/"

    private func result(_ installed: String, _ destination: String, status: Int = 200) -> ReleaseCheck? {
        let response = HTTPURLResponse(url: URL(string: destination)!, statusCode: status,
                                       httpVersion: nil, headerFields: nil)!
        return ReleaseCheck(installedVersion: installed, response: response)
    }

    func testLatestReleaseURL() {
        XCTAssertEqual(ReleaseCheck.latestURL.absoluteString, "https://github.com/CtrlcvsNya/TaskMgr-for-macOS/releases/latest")
    }

    func testEqualVersionsWithAndWithoutTagPrefix() {
        XCTAssertEqual(result("1.0.6", prefix + "1.0.6"), .upToDate)
        XCTAssertEqual(result("1.0.6", prefix + "v1.0.6"), .upToDate)
        XCTAssertEqual(result("1.2.0", prefix + "1.2"), .upToDate)
    }

    func testUpdateKeepsExactReleaseLinkAndComparesNumerically() {
        let url = prefix + "v1.10.0"
        XCTAssertEqual(result("1.9.12", url), .available(version: "1.10.0", url: URL(string: url)!))
        XCTAssertEqual(result("1.0.9", prefix + "1.0.10"),
                       .available(version: "1.0.10", url: URL(string: prefix + "1.0.10")!))
    }

    func testNeverSuggestsDowngrade() {
        XCTAssertEqual(result("1.0.7", prefix + "1.0.6"), .installedIsNewer(latest: "1.0.6"))
        XCTAssertEqual(result("2.0.0", prefix + "1.99.9"), .installedIsNewer(latest: "1.99.9"))
    }

    func testErrorsAndUntrustedRedirectsAreNotReleases() {
        for status in [302, 403, 404, 429, 500] {
            XCTAssertNil(result("1.0.6", prefix + "1.0.7", status: status))
        }
        for url in ["https://github.com/CtrlcvsNya/TaskMgr-for-macOS/releases/latest",
                    "https://github.com/another/TaskMgr-for-macOS/releases/tag/2.0.0",
                    "https://example.com/CtrlcvsNya/TaskMgr-for-macOS/releases/tag/2.0.0",
                    "http://github.com/CtrlcvsNya/TaskMgr-for-macOS/releases/tag/2.0.0"] {
            XCTAssertNil(result("1.0.6", url))
        }
    }

    func testRejectsInvalidAndPrereleaseVersions() {
        for tag in ["", "v", "1..7", "1.2.3.4", "v1.0.7-beta.1", "1.0.7/extra", "2.0.0?test", "nightly"] {
            XCTAssertNil(result("1.0.6", prefix + tag))
        }
        XCTAssertNil(result("invalid", prefix + "1.0.7"))
    }
}
