//
//  MenuBarLabelFormatTests.swift
//  xcReleaseWatcherTests
//

import Testing
@testable import xcReleaseWatcher

struct MenuBarLabelFormatTests {
    @Test func textForBetaRelease() throws {
        let release = try Fixtures.release(Fixtures.beta)
        #expect(MenuBarLabelFormat.compact.text(for: release) == "27.0 B3")
        #expect(MenuBarLabelFormat.full.text(for: release) == "27.0 Beta 3")
        #expect(MenuBarLabelFormat.prefixedCompact.text(for: release) == "Xcode 27.0 B3")
        #expect(MenuBarLabelFormat.prefixedFullDate.text(for: release) == "Xcode 27.0 Beta 3 (\(release.formattedDate))")
        #expect(MenuBarLabelFormat.iconOnly.text(for: release) == nil)
    }

    @Test func textForFinalRelease() throws {
        let release = try Fixtures.release(Fixtures.finalRelease)
        #expect(MenuBarLabelFormat.compact.text(for: release) == "26.6")
        #expect(MenuBarLabelFormat.full.text(for: release) == "26.6")
        #expect(MenuBarLabelFormat.prefixedCompact.text(for: release) == "Xcode 26.6")
    }

    @Test func iconVisibilityPerFormat() {
        #expect(MenuBarLabelFormat.compact.alwaysShowsIcon)
        #expect(MenuBarLabelFormat.full.alwaysShowsIcon)
        #expect(MenuBarLabelFormat.iconOnly.alwaysShowsIcon)
        #expect(!MenuBarLabelFormat.prefixedCompact.alwaysShowsIcon)
        #expect(!MenuBarLabelFormat.prefixedFullDate.alwaysShowsIcon)
    }

    @Test func exampleNamesUseLiveReleaseWhenAvailable() throws {
        let release = try Fixtures.release(Fixtures.beta)
        #expect(MenuBarLabelFormat.compact.exampleName(for: release) == "27.0 B3")
        #expect(MenuBarLabelFormat.prefixedCompact.exampleName(for: release) == "Xcode 27.0 B3")
        #expect(MenuBarLabelFormat.iconOnly.exampleName(for: release) == "Icon Only")
    }

    @Test func exampleNamesFallBackToSamples() {
        #expect(MenuBarLabelFormat.compact.exampleName(for: nil) == "27.0 B3")
        #expect(MenuBarLabelFormat.full.exampleName(for: nil) == "27.0 Beta 3")
        #expect(MenuBarLabelFormat.prefixedCompact.exampleName(for: nil) == "Xcode 27.0 B3")
        #expect(MenuBarLabelFormat.prefixedFullDate.exampleName(for: nil) == "Xcode 27.0 Beta 3 (6 Jul 26)")
        #expect(MenuBarLabelFormat.iconOnly.exampleName(for: nil) == "Icon Only")
    }

    @Test func rawValuesAreStableForPersistence() {
        #expect(MenuBarLabelFormat(rawValue: "compact") == .compact)
        #expect(MenuBarLabelFormat(rawValue: "full") == .full)
        #expect(MenuBarLabelFormat(rawValue: "prefixedCompact") == .prefixedCompact)
        #expect(MenuBarLabelFormat(rawValue: "prefixedFullDate") == .prefixedFullDate)
        #expect(MenuBarLabelFormat(rawValue: "iconOnly") == .iconOnly)
    }
}
