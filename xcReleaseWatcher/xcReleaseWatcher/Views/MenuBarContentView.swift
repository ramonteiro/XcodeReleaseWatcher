//
//  MenuBarContentView.swift
//  xcReleaseWatcher
//

import SwiftUI

/// The dropdown shown when the menu bar item is clicked.
struct MenuBarContentView: View {
    @Bindable var viewModel: ReleaseWatcherViewModel
    @Environment(\.openURL) private var openURL

    private static let loginItemsSettingsURL =
        URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension")

    var body: some View {
        if let latest = viewModel.latest {
            Text("Released \(latest.formattedDate)")
            if let requires = latest.requires {
                Text("Requires macOS \(requires)")
            }
            if let installed = viewModel.installedVersion {
                Text(viewModel.installedIsOutdated
                     ? "Installed: \(installed) — update available"
                     : "Installed: \(installed)")
            }

            Divider()

            Button("Download Xcode \(latest.shortLabel)…") {
                openURL(latest.downloadPageURL)
            }
        } else if let lastError = viewModel.lastError {
            Text(lastError)
        }
        if let lastUpdated = viewModel.lastUpdated {
            Text("Checked \(lastUpdated.formatted(date: .omitted, time: .shortened))")
        }

        Divider()

        Button("Refresh Now") {
            Task { await viewModel.refresh() }
        }

        Picker("Fetch Frequency", selection: $viewModel.fetchFrequency) {
            ForEach(FetchFrequency.allCases, id: \.self) { frequency in
                Text(frequency.displayName).tag(frequency)
            }
        }

        Picker("Label Format", selection: $viewModel.labelFormat) {
            ForEach(MenuBarLabelFormat.allCases, id: \.self) { format in
                Text(format.exampleName(for: viewModel.latest)).tag(format)
            }
        }

        Toggle("Start at Login", isOn: $viewModel.launchAtLogin)

        if viewModel.loginItemNeedsApproval, let url = Self.loginItemsSettingsURL {
            Button("Allow in System Settings…") {
                openURL(url)
            }
        }

        Divider()

        Button("Quit") {
            NSApplication.shared.terminate(nil)
        }
    }
}
