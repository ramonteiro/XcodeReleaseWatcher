//
//  VersionNumberTests.swift
//  xcReleaseWatcherTests
//

import Testing
@testable import xcReleaseWatcher

struct VersionNumberTests {
    @Test func parsesComponents() {
        #expect(VersionNumber("26.4.1").components == [26, 4, 1])
        #expect(VersionNumber("27.0").components == [27, 0])
    }

    @Test func ordersVersions() {
        #expect(VersionNumber("26.4") < VersionNumber("26.4.1"))
        #expect(VersionNumber("26.4.1") < VersionNumber("27.0"))
        #expect(VersionNumber("9.3") < VersionNumber("10.0"))
        #expect(!(VersionNumber("27.0") < VersionNumber("26.4.1")))
    }

    @Test func treatsMissingComponentsAsZero() {
        #expect(VersionNumber("26.4") == VersionNumber("26.4.0"))
        #expect(VersionNumber("27") == VersionNumber("27.0.0"))
    }

    @Test func handlesMalformedComponents() {
        #expect(VersionNumber("26.x").components == [26, 0])
        #expect(VersionNumber("").components.isEmpty)
        #expect(VersionNumber("") < VersionNumber("0.1"))
    }

    @Test func describesItself() {
        #expect(VersionNumber("26.4.1").description == "26.4.1")
    }
}
