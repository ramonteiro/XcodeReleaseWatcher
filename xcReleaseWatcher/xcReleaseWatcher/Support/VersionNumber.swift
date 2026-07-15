//
//  VersionNumber.swift
//  xcReleaseWatcher
//

import Foundation

/// A dotted numeric version ("26.4.1") comparable component-wise,
/// treating missing components as zero (26.4 == 26.4.0).
struct VersionNumber: Comparable, CustomStringConvertible {
    let components: [Int]

    init(_ string: String) {
        components = string.split(separator: ".").map { Int($0) ?? 0 }
    }

    var description: String {
        components.map(String.init).joined(separator: ".")
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        compare(lhs, rhs) == .orderedSame
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        compare(lhs, rhs) == .orderedAscending
    }

    private static func compare(_ lhs: Self, _ rhs: Self) -> ComparisonResult {
        for index in 0..<max(lhs.components.count, rhs.components.count) {
            let l = index < lhs.components.count ? lhs.components[index] : 0
            let r = index < rhs.components.count ? rhs.components[index] : 0
            if l != r { return l < r ? .orderedAscending : .orderedDescending }
        }
        return .orderedSame
    }
}
