//
//  ReleaseWatcherViewModel.swift
//  xcReleaseWatcher
//

import Foundation
import Observation

/// Drives the menu bar item: holds the latest release, polls the API on a
/// configurable schedule, and exposes user settings.
@Observable
@MainActor
final class ReleaseWatcherViewModel {
    private static let fetchFrequencyKey = "fetchFrequency"
    private static let labelFormatKey = "menuBarLabelFormat"

    private(set) var latest: XcodeRelease?
    private(set) var lastError: String?
    private(set) var lastUpdated: Date?

    let installedVersion: String?

    var fetchFrequency: FetchFrequency {
        didSet {
            guard fetchFrequency != oldValue else { return }
            defaults.set(fetchFrequency.rawValue, forKey: Self.fetchFrequencyKey)
            startRefreshLoop(fetchImmediately: false)
        }
    }

    var labelFormat: MenuBarLabelFormat {
        didSet {
            guard labelFormat != oldValue else { return }
            defaults.set(labelFormat.rawValue, forKey: Self.labelFormatKey)
        }
    }

    var launchAtLogin: Bool {
        didSet {
            guard launchAtLogin != oldValue, !isRevertingLaunchAtLogin else { return }
            do {
                try loginItems.setEnabled(launchAtLogin)
            } catch {
                lastError = error.localizedDescription
                isRevertingLaunchAtLogin = true
                launchAtLogin = loginItems.isEnabled
                isRevertingLaunchAtLogin = false
            }
        }
    }

    @ObservationIgnored private var isRevertingLaunchAtLogin = false

    @ObservationIgnored private let fetcher: any XcodeReleaseFetching
    @ObservationIgnored private let loginItems: any LoginItemManaging
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var refreshTask: Task<Void, Never>?

    init(
        fetcher: any XcodeReleaseFetching = XcodeReleaseClient(),
        installedXcode: any InstalledXcodeProviding = InstalledXcodeInspector(),
        loginItems: any LoginItemManaging = LoginItemService(),
        userDefaults: UserDefaults = .standard,
        startsRefreshLoop: Bool = true
    ) {
        self.fetcher = fetcher
        self.loginItems = loginItems
        self.defaults = userDefaults
        installedVersion = installedXcode.installedVersion
        fetchFrequency = userDefaults.string(forKey: Self.fetchFrequencyKey)
            .flatMap(FetchFrequency.init(rawValue:)) ?? .sixHours
        labelFormat = userDefaults.string(forKey: Self.labelFormatKey)
            .flatMap(MenuBarLabelFormat.init(rawValue:)) ?? .compact
        launchAtLogin = loginItems.isEnabled
        if startsRefreshLoop {
            startRefreshLoop(fetchImmediately: true)
        }
    }

    deinit {
        refreshTask?.cancel()
    }

    var menuBarLabel: String? {
        if let latest {
            return labelFormat.text(for: latest)
        }
        return lastError == nil ? "Xcode …" : "Xcode ⚠︎"
    }

    /// The icon is dropped only by formats that spell out "Xcode" — and even
    /// then it returns while an update is available, so the outdated signal
    /// is never lost.
    var showsIcon: Bool {
        latest == nil || labelFormat.alwaysShowsIcon || installedIsOutdated
    }

    /// True when an Xcode is installed and its version is lower than the latest release's.
    var installedIsOutdated: Bool {
        guard let installedVersion, let latest else { return false }
        return VersionNumber(installedVersion) < VersionNumber(latest.version.number)
    }

    func refresh() async {
        do {
            latest = try await fetcher.fetchLatest()
            lastUpdated = .now
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func startRefreshLoop(fetchImmediately: Bool) {
        refreshTask?.cancel()
        let interval = fetchFrequency.interval
        refreshTask = Task { [weak self] in
            if !fetchImmediately {
                try? await Task.sleep(for: interval)
            }
            while !Task.isCancelled {
                await self?.refresh()
                try? await Task.sleep(for: interval)
            }
        }
    }
}
