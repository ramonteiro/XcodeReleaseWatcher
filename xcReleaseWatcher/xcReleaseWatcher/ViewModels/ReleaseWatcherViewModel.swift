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
    private static let launchAtLoginKey = "launchAtLogin"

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

    /// The user's intent, persisted separately from the system state: macOS can
    /// drop or disable the login item behind our back, and the stored intent is
    /// what lets `reconcileLoginItem()` notice and repair that.
    var launchAtLogin: Bool {
        didSet {
            guard launchAtLogin != oldValue, !isRevertingLaunchAtLogin else { return }
            do {
                try loginItems.setEnabled(launchAtLogin)
                defaults.set(launchAtLogin, forKey: Self.launchAtLoginKey)
                loginItemNeedsApproval = launchAtLogin && loginItems.state == .requiresApproval
            } catch {
                lastError = error.localizedDescription
                isRevertingLaunchAtLogin = true
                launchAtLogin = loginItems.isEnabled
                isRevertingLaunchAtLogin = false
            }
        }
    }

    /// True when the login item is registered but switched off in System Settings,
    /// which is the one case the user has to fix themselves.
    private(set) var loginItemNeedsApproval = false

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
        startsRefreshLoop: Bool = true,
        reconcilesLoginItem: Bool = true
    ) {
        self.fetcher = fetcher
        self.loginItems = loginItems
        self.defaults = userDefaults
        installedVersion = installedXcode.installedVersion
        fetchFrequency = userDefaults.string(forKey: Self.fetchFrequencyKey)
            .flatMap(FetchFrequency.init(rawValue:)) ?? .sixHours
        labelFormat = userDefaults.string(forKey: Self.labelFormatKey)
            .flatMap(MenuBarLabelFormat.init(rawValue:)) ?? .compact
        launchAtLogin = userDefaults.object(forKey: Self.launchAtLoginKey) as? Bool
            ?? (loginItems.state == .enabled)
        if reconcilesLoginItem {
            reconcileLoginItem()
        }
        if startsRefreshLoop {
            startRefreshLoop(fetchImmediately: true)
        }
    }

    deinit {
        refreshTask?.cancel()
    }

    /// Re-asserts the login item on every launch.
    ///
    /// `register()` is only ever called when the toggle flips, so a record that
    /// went stale — the bundle was replaced at the same path, or was registered
    /// from a build directory that no longer exists — would otherwise stay broken
    /// forever while System Settings keeps listing the app. Registering again
    /// rewrites the record against the bundle we are actually running from.
    private func reconcileLoginItem() {
        guard launchAtLogin else {
            loginItemNeedsApproval = false
            return
        }
        // Never rewrite the record from a build directory — that is how it ends
        // up pointing at a bundle that no longer exists.
        guard loginItems.isInstalledCopy else { return }
        switch loginItems.state {
        case .requiresApproval:
            loginItemNeedsApproval = true
        case .enabled, .notRegistered, .notFound:
            loginItemNeedsApproval = false
            do {
                try loginItems.setEnabled(true)
            } catch {
                lastError = error.localizedDescription
            }
        }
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
