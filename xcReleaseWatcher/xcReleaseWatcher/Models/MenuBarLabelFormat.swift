//
//  MenuBarLabelFormat.swift
//  xcReleaseWatcher
//

import Foundation

/// How the latest release is rendered in the menu bar.
enum MenuBarLabelFormat: String, CaseIterable {
    /// "27.0 B3" with the status icon.
    case compact
    /// "27.0 Beta 3" with the status icon.
    case full
    /// "Xcode 27.0 B3"; the word replaces the icon unless an update is available.
    case prefixedCompact
    /// "Xcode 27.0 Beta 3 (6 Jul 26)"; same icon rule as `prefixedCompact`.
    case prefixedFullDate
    /// Status icon only.
    case iconOnly

    /// The label text for a release; nil when the format shows no text.
    func text(for release: XcodeRelease) -> String? {
        switch self {
        case .compact: release.compactLabel
        case .full: release.shortLabel
        case .prefixedCompact: "Xcode \(release.compactLabel)"
        case .prefixedFullDate: "Xcode \(release.displayLabel)"
        case .iconOnly: nil
        }
    }

    /// Whether the icon accompanies the text even when up to date.
    /// The "Xcode"-prefixed formats drop it and rely on the outdated badge alone.
    var alwaysShowsIcon: Bool {
        switch self {
        case .compact, .full, .iconOnly: true
        case .prefixedCompact, .prefixedFullDate: false
        }
    }

    /// Picker row title: a live preview using the current release when
    /// available, otherwise a representative sample.
    func exampleName(for release: XcodeRelease?) -> String {
        if self == .iconOnly {
            return "Icon Only"
        }
        if let release, let text = text(for: release) {
            return text
        }
        switch self {
        case .compact: return "27.0 B3"
        case .full: return "27.0 Beta 3"
        case .prefixedCompact: return "Xcode 27.0 B3"
        case .prefixedFullDate: return "Xcode 27.0 Beta 3 (6 Jul 26)"
        case .iconOnly: return "Icon Only"
        }
    }
}
