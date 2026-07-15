//
//  XcodeRelease.swift
//  xcReleaseWatcher
//

import Foundation

struct XcodeRelease: Decodable {
    struct Version: Decodable {
        struct ReleaseKind: Decodable {
            var release: Bool?
            var beta: Int?
            var rc: Int?
            var gm: Bool?
            var gmSeed: Int?
            var dp: Int?
        }

        var number: String
        var build: String?
        var release: ReleaseKind?
    }

    struct ReleaseDate: Decodable {
        var day: Int
        var month: Int
        var year: Int
    }

    struct Links: Decodable {
        struct Link: Decodable {
            var url: URL
        }

        var notes: Link?
        var download: Link?
    }

    var version: Version
    var date: ReleaseDate
    var requires: String?
    var links: Links?

    var releaseSuffix: String? {
        guard let kind = version.release else { return nil }
        if let beta = kind.beta { return "Beta \(beta)" }
        if let rc = kind.rc { return "RC \(rc)" }
        if let gmSeed = kind.gmSeed { return "GM Seed \(gmSeed)" }
        if kind.gm == true { return "GM" }
        if let dp = kind.dp { return "DP \(dp)" }
        return nil
    }

    var releaseDate: Date? {
        DateComponents(
            calendar: Calendar(identifier: .gregorian),
            year: date.year,
            month: date.month,
            day: date.day
        ).date
    }

    var formattedDate: String {
        guard let releaseDate else { return "\(date.day)/\(date.month)/\(date.year)" }
        return releaseDate.formatted(.dateTime.day().month(.abbreviated).year(.twoDigits))
    }

    /// Apple's More Downloads page pre-searched for this release, e.g.
    /// "https://developer.apple.com/download/all/?q=Xcode 27 beta 3".
    /// Direct .xip URLs need an Apple Developer session cookie; this page
    /// loads without one and handles sign-in.
    var downloadPageURL: URL {
        var query = "Xcode"
        if let file = links?.download?.url.lastPathComponent, file.hasSuffix(".xip") {
            query = file.dropLast(4)
                .replacingOccurrences(of: "_", with: " ")
                .replacingOccurrences(of: " Apple silicon", with: "")
        }
        var components = URLComponents(string: "https://developer.apple.com/download/all/")!
        components.queryItems = [URLQueryItem(name: "q", value: query)]
        return components.url!
    }

    /// Abbreviated form for the menu bar: "B3", "RC1"; nil for final releases.
    var compactSuffix: String? {
        guard let kind = version.release else { return nil }
        if let beta = kind.beta { return "B\(beta)" }
        if let rc = kind.rc { return "RC\(rc)" }
        return releaseSuffix
    }

    /// e.g. "27.0 B3"; "27.0" for a final release.
    var compactLabel: String {
        if let compactSuffix {
            return "\(version.number) \(compactSuffix)"
        }
        return version.number
    }

    /// e.g. "27.0 Beta 3"
    var shortLabel: String {
        var label = version.number
        if let releaseSuffix {
            label += " \(releaseSuffix)"
        }
        return label
    }

    /// e.g. "27.0 Beta 3 (6 Jul 26)"
    var displayLabel: String {
        "\(shortLabel) (\(formattedDate))"
    }
}
