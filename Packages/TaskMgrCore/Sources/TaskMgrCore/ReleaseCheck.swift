import Foundation

/// The result of comparing a GitHub release with CFBundleShortVersionString.
public enum ReleaseCheck: Equatable, Sendable {
    case upToDate
    case installedIsNewer(latest: String)
    case available(version: String, url: URL)

    public static let repositoryURL = URL(string: "https://github.com/CtrlcvsNya/TaskMgr-for-macOS")!
    public static let latestURL = repositoryURL.appending(path: "releases/latest")

    /// GitHub redirects the public latest-release link to the published tag.
    /// HEAD follows that redirect without downloading the page or the installer.
    public static func check(installedVersion: String) async throws -> Self {
        var request = URLRequest(url: latestURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
        request.httpMethod = "HEAD"
        request.httpShouldHandleCookies = false
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse,
              let result = Self(installedVersion: installedVersion, response: http) else {
            throw URLError(.badServerResponse)
        }
        return result
    }

    init?(installedVersion: String, response: HTTPURLResponse) {
        let prefix = Self.repositoryURL.absoluteString + "/releases/tag/"
        guard response.statusCode == 200, let url = response.url,
              url.absoluteString.hasPrefix(prefix) else { return nil }
        var tag = url.absoluteString.dropFirst(prefix.count)
        if tag.first == "v" || tag.first == "V" { tag = tag.dropFirst() }
        guard let latest = Self.components(tag),
              let installed = Self.components(installedVersion[...]) else { return nil }

        if installed == latest {
            self = .upToDate
        } else if installed.lexicographicallyPrecedes(latest) {
            self = .available(version: String(tag), url: url)
        } else {
            self = .installedIsNewer(latest: String(tag))
        }
    }

    /// Compare numeric components and treat omitted patch numbers as zero.
    private static func components(_ version: Substring) -> [Int]? {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...3).contains(parts.count) else { return nil }
        var numbers = [0, 0, 0]
        for (index, part) in parts.enumerated() {
            guard part.utf8.allSatisfy({ (48...57).contains($0) }), let number = Int(part) else { return nil }
            numbers[index] = number
        }
        return numbers
    }
}
