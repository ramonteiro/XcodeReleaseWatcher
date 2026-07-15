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

    var session: URLSession = .shared

    func fetchLatest() async throws -> XcodeRelease {
        let (data, _) = try await session.data(from: Self.endpoint)
        let releases = try JSONDecoder().decode([XcodeRelease].self, from: data)
        guard let latest = releases.first else {
            throw URLError(.cannotParseResponse)
        }
        return latest
    }
}
