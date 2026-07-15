//
//  LoginItemService.swift
//  xcReleaseWatcher
//

import Foundation
import ServiceManagement

/// Manages whether the app starts at login.
protocol LoginItemManaging {
    var isEnabled: Bool { get }
    func setEnabled(_ enabled: Bool) throws
}

/// Registers the main app as a login item through ServiceManagement.
struct LoginItemService: LoginItemManaging {
    var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
