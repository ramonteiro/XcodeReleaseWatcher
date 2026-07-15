//
//  xcReleaseWatcherApp.swift
//  xcReleaseWatcher
//
//  Created by Raphael Monteiro on 15/07/26.
//

import SwiftUI

@main
struct xcReleaseWatcherApp: App {
    @State private var model = ReleaseWatcherModel()
    @Environment(\.openURL) private var openURL

    var body: some Scene {
        MenuBarExtra {
            if let latest = model.latest {
                Text("Released \(latest.formattedDate)")
                if let requires = latest.requires {
                    Text("Requires macOS \(requires)")
                }
                if let installed = model.installedVersion {
                    Text(model.installedIsOutdated
                         ? "Installed: \(installed) — update available"
                         : "Installed: \(installed)")
                }

                Divider()

                Button("Download Xcode \(latest.shortLabel)…") {
                    openURL(latest.downloadPageURL)
                }
            } else if let lastError = model.lastError {
                Text(lastError)
            }
            if let lastUpdated = model.lastUpdated {
                Text("Checked \(lastUpdated.formatted(date: .omitted, time: .shortened))")
            }

            Divider()

            Button("Refresh Now") {
                Task { await model.refresh() }
            }

            Picker("Fetch Frequency", selection: $model.fetchFrequency) {
                ForEach(FetchFrequency.allCases, id: \.self) { frequency in
                    Text(frequency.displayName).tag(frequency)
                }
            }

            Toggle("Start at Login", isOn: $model.launchAtLogin)

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        } label: {
            if model.installedIsOutdated {
                Image("hammerClock")
            } else {
                Image(systemName: "hammer")
            }
            Text(model.menuBarLabel)
        }
        .menuBarExtraStyle(.menu)
    }
}
