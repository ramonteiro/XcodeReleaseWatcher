//
//  FetchFrequency.swift
//  xcReleaseWatcher
//

import Foundation

/// How often the app polls xcodereleases.com for new releases.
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
