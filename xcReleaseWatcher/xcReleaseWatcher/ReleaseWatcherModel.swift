//
//  ReleaseWatcherModel.swift
//  xcReleaseWatcher
//

import AppKit
import Foundation
import Observation
import ServiceManagement

enum FetchFrequency: String, CaseIterable {
    case hourly
    case sixHours
    case daily

    var displayName: String {
        switch self {
        case .hourly: "Every Hour"
        case .sixHours: "Every 6 Hours"
        case .daily: "Daily"
        }
    }

    var interval: Duration {
        switch self {
        case .hourly: .seconds(60 * 60)
        case .sixHours: .seconds(6 * 60 * 60)
        case .daily: .seconds(24 * 60 * 60)
        }
    }
}

@Observable
@MainActor
final class ReleaseWatcherModel {
    private static let dataURL = URL(string: "https://xcodereleases.com/data.json")!
    private static let fetchFrequencyKey = "fetchFrequency"

    var latest: XcodeRelease?
    var lastError: String?
    var lastUpdated: Date?

    var fetchFrequency: FetchFrequency {
        didSet {
            guard fetchFrequency != oldValue else { return }
            UserDefaults.standard.set(fetchFrequency.rawValue, forKey: Self.fetchFrequencyKey)
            startRefreshLoop(fetchImmediately: false)
        }
    }

    var launchAtLogin: Bool {
        didSet {
            guard launchAtLogin != oldValue else { return }
            do {
                if launchAtLogin {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                lastError = error.localizedDescription
                launchAtLogin = SMAppService.mainApp.status == .enabled
            }
        }
    }

    /// CFBundleShortVersionString of the locally installed Xcode, e.g. "26.4".
    let installedVersion: String? = {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.dt.Xcode"),
              let version = Bundle(url: url)?.infoDictionary?["CFBundleShortVersionString"] as? String
        else { return nil }
        return version
    }()

    @ObservationIgnored
    private var refreshTask: Task<Void, Never>?

    init() {
        fetchFrequency = UserDefaults.standard.string(forKey: Self.fetchFrequencyKey)
            .flatMap(FetchFrequency.init(rawValue:)) ?? .sixHours
        launchAtLogin = SMAppService.mainApp.status == .enabled
        startRefreshLoop(fetchImmediately: true)
    }

    deinit {
        refreshTask?.cancel()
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

    var menuBarLabel: String {
        if let latest {
            return latest.compactLabel
        }
        return lastError == nil ? "Xcode …" : "Xcode ⚠︎"
    }

    /// True when an Xcode is installed and its version number is lower than the latest release's.
    var installedIsOutdated: Bool {
        guard let installedVersion, let latest else { return false }
        return Self.compareVersions(installedVersion, latest.version.number) == .orderedAscending
    }

    private static func compareVersions(_ lhs: String, _ rhs: String) -> ComparisonResult {
        let l = lhs.split(separator: ".").map { Int($0) ?? 0 }
        let r = rhs.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(l.count, r.count) {
            let a = i < l.count ? l[i] : 0
            let b = i < r.count ? r[i] : 0
            if a != b { return a < b ? .orderedAscending : .orderedDescending }
        }
        return .orderedSame
    }

    func refresh() async {
        do {
            let (data, _) = try await URLSession.shared.data(from: Self.dataURL)
            let releases = try JSONDecoder().decode([XcodeRelease].self, from: data)
            guard let first = releases.first else {
                throw URLError(.cannotParseResponse)
            }
            latest = first
            lastUpdated = .now
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }
}
