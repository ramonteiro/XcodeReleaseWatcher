//
//  XcodeReleaseClient.swift
//  xcReleaseWatcher
//

import Foundation

/// Abstraction over the xcodereleases.com API.
protocol XcodeReleaseFetching {
    /// Returns the most recent Xcode release.
    func fetchLatest() async throws -> XcodeRelease
}

/// Fetches release data from https://xcodereleases.com/data.json,
/// which lists releases newest-first.
struct XcodeReleaseClient: XcodeReleaseFetching {
    private static let endpoint = URL(string: "https://xcodereleases.com/data.json")!

    /// Ephemeral, so nothing is written to `Library/Caches`. With `.shared` the
    /// multi-megabyte `data.json` landed in the URL disk cache, and when the disk
    /// runs low macOS's CacheDelete purges sandboxed apps' container caches by
    /// *terminating the running app* (`0xBADDD15C CacheDeleteAppContainerCaches`).
    /// Nothing relaunches it afterwards, so the app looked as if it never started
    /// at login. A poller wants fresh data every time anyway.
    var session: URLSession = URLSession(configuration: .ephemeral)

    func fetchLatest() async throws -> XcodeRelease {
        let (data, _) = try await session.data(from: Self.endpoint)
        let releases = try JSONDecoder().decode([XcodeRelease].self, from: data)
        guard let latest = releases.first else {
            throw URLError(.cannotParseResponse)
        }
        return latest
    }
}
