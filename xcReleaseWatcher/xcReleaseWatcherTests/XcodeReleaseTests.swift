//
//  XcodeReleaseTests.swift
//  xcReleaseWatcherTests
//

import Foundation
import Testing
@testable import xcReleaseWatcher

struct XcodeReleaseTests {
    // MARK: Decoding

    @Test func decodesBetaRelease() throws {
        let release = try Fixtures.release(Fixtures.beta)
        #expect(release.version.number == "27.0")
        #expect(release.version.build == "27A5218g")
        #expect(release.version.release?.beta == 3)
        #expect(release.date.day == 6)
        #expect(release.requires == "26.4")
        #expect(release.links?.download?.url.lastPathComponent == "Xcode_27_beta_3.xip")
    }

    @Test func decodesMinimalRelease() throws {
        let release = try Fixtures.release(Fixtures.minimal)
        #expect(release.version.release == nil)
        #expect(release.requires == nil)
        #expect(release.links == nil)
    }

    // MARK: Labels

    @Test func betaLabels() throws {
        let release = try Fixtures.release(Fixtures.beta)
        #expect(release.compactSuffix == "B3")
        #expect(release.compactLabel == "27.0 B3")
        #expect(release.shortLabel == "27.0 Beta 3")
        #expect(release.displayLabel == "27.0 Beta 3 (\(release.formattedDate))")
    }

    @Test func releaseCandidateLabels() throws {
        let release = try Fixtures.release(Fixtures.releaseCandidate)
        #expect(release.compactSuffix == "RC1")
        #expect(release.compactLabel == "26.6 RC1")
        #expect(release.shortLabel == "26.6 RC 1")
    }

    @Test func finalReleaseLabels() throws {
        let release = try Fixtures.release(Fixtures.finalRelease)
        #expect(release.compactSuffix == nil)
        #expect(release.compactLabel == "26.6")
        #expect(release.shortLabel == "26.6")
    }

    // MARK: Dates

    @Test func releaseDateMatchesComponents() throws {
        let release = try Fixtures.release(Fixtures.beta)
        let date = try #require(release.releaseDate)
        let components = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        #expect(components.year == 2026)
        #expect(components.month == 7)
        #expect(components.day == 6)
    }

    // MARK: Download page URL

    @Test func downloadPageURLForBeta() throws {
        let release = try Fixtures.release(Fixtures.beta)
        let components = try #require(URLComponents(url: release.downloadPageURL, resolvingAgainstBaseURL: false))
        #expect(components.host == "developer.apple.com")
        #expect(components.path == "/download/all/")
        #expect(components.queryItems?.first(where: { $0.name == "q" })?.value == "Xcode 27 beta 3")
    }

    @Test func downloadPageURLStripsAppleSiliconSuffix() throws {
        let release = try Fixtures.release(Fixtures.finalRelease)
        let components = try #require(URLComponents(url: release.downloadPageURL, resolvingAgainstBaseURL: false))
        #expect(components.queryItems?.first(where: { $0.name == "q" })?.value == "Xcode 26.6")
    }

    @Test func downloadPageURLFallsBackWithoutDownloadLink() throws {
        let release = try Fixtures.release(Fixtures.minimal)
        let components = try #require(URLComponents(url: release.downloadPageURL, resolvingAgainstBaseURL: false))
        #expect(components.queryItems?.first(where: { $0.name == "q" })?.value == "Xcode")
    }
}
