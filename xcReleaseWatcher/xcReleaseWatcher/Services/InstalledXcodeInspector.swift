//
//  InstalledXcodeInspector.swift
//  xcReleaseWatcher
//

import AppKit

/// Provides the version of the Xcode installed on this machine, if any.
protocol InstalledXcodeProviding {
    var installedVersion: String? { get }
}

/// Locates Xcode through Launch Services and reads its bundle version.
struct InstalledXcodeInspector: InstalledXcodeProviding {
    var installedVersion: String? {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.dt.Xcode"),
              let version = Bundle(url: url)?.infoDictionary?["CFBundleShortVersionString"] as? String
        else { return nil }
        return version
    }
}
