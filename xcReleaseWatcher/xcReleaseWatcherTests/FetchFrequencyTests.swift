//
//  FetchFrequencyTests.swift
//  xcReleaseWatcherTests
//

import Testing
@testable import xcReleaseWatcher

struct FetchFrequencyTests {
    @Test func intervals() {
        #expect(FetchFrequency.hourly.interval == .seconds(3_600))
        #expect(FetchFrequency.sixHours.interval == .seconds(21_600))
        #expect(FetchFrequency.daily.interval == .seconds(86_400))
    }

    @Test func rawValuesAreStableForPersistence() {
        #expect(FetchFrequency(rawValue: "hourly") == .hourly)
        #expect(FetchFrequency(rawValue: "sixHours") == .sixHours)
        #expect(FetchFrequency(rawValue: "daily") == .daily)
    }

    @Test func displayNames() {
        #expect(FetchFrequency.hourly.displayName == "Every Hour")
        #expect(FetchFrequency.sixHours.displayName == "Every 6 Hours")
        #expect(FetchFrequency.daily.displayName == "Daily")
    }
}
