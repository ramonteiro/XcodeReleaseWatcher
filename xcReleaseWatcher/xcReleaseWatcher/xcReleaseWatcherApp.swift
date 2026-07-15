//
//  xcReleaseWatcherApp.swift
//  xcReleaseWatcher
//
//  Created by Raphael Monteiro on 15/07/26.
//

import SwiftUI

@main
struct xcReleaseWatcherApp: App {
    @State private var viewModel = ReleaseWatcherViewModel()

    var body: some Scene {
        MenuBarExtra {
            MenuBarContentView(viewModel: viewModel)
        } label: {
            if viewModel.showsIcon {
                if viewModel.installedIsOutdated {
                    Image("hammerClock")
                } else {
                    Image(systemName: "hammer")
                }
            }
            if let label = viewModel.menuBarLabel {
                Text(label)
            }
        }
        .menuBarExtraStyle(.menu)
    }
}
