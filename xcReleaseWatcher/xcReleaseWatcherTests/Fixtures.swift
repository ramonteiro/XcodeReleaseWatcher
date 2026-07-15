//
//  Fixtures.swift
//  xcReleaseWatcherTests
//

import Foundation
@testable import xcReleaseWatcher

enum Fixtures {
    static func release(_ json: String) throws -> XcodeRelease {
        try JSONDecoder().decode(XcodeRelease.self, from: Data(json.utf8))
    }

    static let beta = """
    {
      "version": { "number": "27.0", "build": "27A5218g", "release": { "beta": 3 } },
      "date": { "day": 6, "month": 7, "year": 2026 },
      "requires": "26.4",
      "links": {
        "download": { "url": "https://download.developer.apple.com/Developer_Tools/Xcode_27_beta_3/Xcode_27_beta_3.xip" },
        "notes": { "url": "https://developer.apple.com/documentation/xcode-release-notes/xcode-27-release-notes" }
      }
    }
    """

    static let releaseCandidate = """
    {
      "version": { "number": "26.6", "build": "26F5033e", "release": { "rc": 1 } },
      "date": { "day": 18, "month": 6, "year": 2026 },
      "requires": "26.0",
      "links": {
        "download": { "url": "https://download.developer.apple.com/Developer_Tools/Xcode_26.6_Release_Candidate/Xcode_26.6_Release_Candidate.xip" }
      }
    }
    """

    static let finalRelease = """
    {
      "version": { "number": "26.6", "build": "26F6001", "release": { "release": true } },
      "date": { "day": 25, "month": 6, "year": 2026 },
      "requires": "26.0",
      "links": {
        "download": { "url": "https://download.developer.apple.com/Developer_Tools/Xcode_26.6/Xcode_26.6_Apple_silicon.xip" }
      }
    }
    """

    static let minimal = """
    {
      "version": { "number": "13.0" },
      "date": { "day": 1, "month": 2, "year": 2021 }
    }
    """
}
