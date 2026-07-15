//
//  ReleaseWatcherViewModelTests.swift
//  xcReleaseWatcherTests
//

import Foundation
import Testing
@testable import xcReleaseWatcher

// MARK: - Test doubles

private final class StubFetcher: XcodeReleaseFetching {
    var result: Result<XcodeRelease, Error>

    init(result: Result<XcodeRelease, Error>) {
        self.result = result
    }

    func fetchLatest() async throws -> XcodeRelease {
        try result.get()
    }
}

private struct StubInstalledXcode: InstalledXcodeProviding {
    var installedVersion: String?
}

private final class SpyLoginItems: LoginItemManaging {
    var isEnabled = false
    var errorToThrow: Error?
    private(set) var receivedValues: [Bool] = []

    func setEnabled(_ enabled: Bool) throws {
        receivedValues.append(enabled)
        if let errorToThrow { throw errorToThrow }
        isEnabled = enabled
    }
}

private struct TestError: LocalizedError {
    var errorDescription: String? { "test failure" }
}

// MARK: - Tests

@MainActor
struct ReleaseWatcherViewModelTests {
    private func makeDefaults() -> UserDefaults {
        let suiteName = "ReleaseWatcherViewModelTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    private func makeViewModel(
        fetcher: StubFetcher = StubFetcher(result: .failure(TestError())),
        installedVersion: String? = nil,
        loginItems: SpyLoginItems = SpyLoginItems(),
        defaults: UserDefaults? = nil
    ) -> ReleaseWatcherViewModel {
        ReleaseWatcherViewModel(
            fetcher: fetcher,
            installedXcode: StubInstalledXcode(installedVersion: installedVersion),
            loginItems: loginItems,
            userDefaults: defaults ?? makeDefaults(),
            startsRefreshLoop: false
        )
    }

    // MARK: Refresh

    @Test func refreshSuccessPublishesRelease() async throws {
        let release = try Fixtures.release(Fixtures.beta)
        let viewModel = makeViewModel(fetcher: StubFetcher(result: .success(release)))

        await viewModel.refresh()

        #expect(viewModel.latest?.version.number == "27.0")
        #expect(viewModel.lastUpdated != nil)
        #expect(viewModel.lastError == nil)
    }

    @Test func refreshFailureKeepsPreviousReleaseAndRecordsError() async throws {
        let release = try Fixtures.release(Fixtures.beta)
        let fetcher = StubFetcher(result: .success(release))
        let viewModel = makeViewModel(fetcher: fetcher)

        await viewModel.refresh()
        #expect(viewModel.latest != nil)

        fetcher.result = .failure(TestError())
        await viewModel.refresh()

        #expect(viewModel.latest?.version.number == "27.0")
        #expect(viewModel.lastError == "test failure")
    }

    // MARK: Menu bar label

    @Test func menuBarLabelStates() async throws {
        let loading = makeViewModel()
        #expect(loading.menuBarLabel == "Xcode …")

        await loading.refresh()
        #expect(loading.menuBarLabel == "Xcode ⚠︎")

        let release = try Fixtures.release(Fixtures.beta)
        let loaded = makeViewModel(fetcher: StubFetcher(result: .success(release)))
        await loaded.refresh()
        #expect(loaded.menuBarLabel == "27.0 B3")
    }

    // MARK: Outdated detection

    @Test(arguments: [
        ("26.4.1", true),
        ("27.0", false),
        ("27.1", false),
        (nil as String?, false),
    ])
    func installedIsOutdated(installed: String?, expected: Bool) async throws {
        let release = try Fixtures.release(Fixtures.beta) // latest 27.0
        let viewModel = makeViewModel(
            fetcher: StubFetcher(result: .success(release)),
            installedVersion: installed
        )
        await viewModel.refresh()
        #expect(viewModel.installedIsOutdated == expected)
    }

    @Test func notOutdatedBeforeFirstFetch() {
        let viewModel = makeViewModel(installedVersion: "26.4.1")
        #expect(!viewModel.installedIsOutdated)
    }

    // MARK: Fetch frequency persistence

    @Test func fetchFrequencyDefaultsToSixHours() {
        #expect(makeViewModel().fetchFrequency == .sixHours)
    }

    @Test func fetchFrequencyPersistsAcrossInstances() {
        let defaults = makeDefaults()
        let first = makeViewModel(defaults: defaults)
        first.fetchFrequency = .daily

        let second = makeViewModel(defaults: defaults)
        #expect(second.fetchFrequency == .daily)
    }

    // MARK: Label format

    @Test func labelFormatDefaultsToCompact() {
        #expect(makeViewModel().labelFormat == .compact)
    }

    @Test func labelFormatPersistsAcrossInstances() {
        let defaults = makeDefaults()
        let first = makeViewModel(defaults: defaults)
        first.labelFormat = .prefixedFullDate

        let second = makeViewModel(defaults: defaults)
        #expect(second.labelFormat == .prefixedFullDate)
    }

    @Test func menuBarLabelFollowsSelectedFormat() async throws {
        let release = try Fixtures.release(Fixtures.beta)
        let viewModel = makeViewModel(fetcher: StubFetcher(result: .success(release)))
        await viewModel.refresh()

        viewModel.labelFormat = .full
        #expect(viewModel.menuBarLabel == "27.0 Beta 3")

        viewModel.labelFormat = .prefixedCompact
        #expect(viewModel.menuBarLabel == "Xcode 27.0 B3")

        viewModel.labelFormat = .iconOnly
        #expect(viewModel.menuBarLabel == nil)
    }

    @Test func showsIconFollowsFormatAndOutdatedState() async throws {
        let release = try Fixtures.release(Fixtures.beta) // latest 27.0

        // Prefixed format, up to date: no icon.
        let upToDate = makeViewModel(
            fetcher: StubFetcher(result: .success(release)),
            installedVersion: "27.0"
        )
        await upToDate.refresh()
        upToDate.labelFormat = .prefixedCompact
        #expect(!upToDate.showsIcon)

        // Prefixed format, outdated: icon returns.
        let outdated = makeViewModel(
            fetcher: StubFetcher(result: .success(release)),
            installedVersion: "26.4.1"
        )
        await outdated.refresh()
        outdated.labelFormat = .prefixedCompact
        #expect(outdated.showsIcon)

        // Icon-bearing format, up to date: icon stays.
        upToDate.labelFormat = .compact
        #expect(upToDate.showsIcon)

        // Before the first fetch the icon is always shown.
        #expect(makeViewModel().showsIcon)
    }

    // MARK: Launch at login

    @Test func launchAtLoginReflectsServiceState() {
        let loginItems = SpyLoginItems()
        loginItems.isEnabled = true
        #expect(makeViewModel(loginItems: loginItems).launchAtLogin)
        #expect(!makeViewModel().launchAtLogin)
    }

    @Test func enablingLaunchAtLoginCallsService() {
        let loginItems = SpyLoginItems()
        let viewModel = makeViewModel(loginItems: loginItems)

        viewModel.launchAtLogin = true

        #expect(loginItems.receivedValues == [true])
        #expect(loginItems.isEnabled)
        #expect(viewModel.lastError == nil)
    }

    @Test func failedLaunchAtLoginChangeRevertsAndRecordsError() {
        let loginItems = SpyLoginItems()
        loginItems.errorToThrow = TestError()
        let viewModel = makeViewModel(loginItems: loginItems)

        viewModel.launchAtLogin = true

        #expect(viewModel.launchAtLogin == false)
        #expect(loginItems.receivedValues == [true])
        #expect(viewModel.lastError == "test failure")
    }
}
