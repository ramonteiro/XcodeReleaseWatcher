//
//  LoginItemService.swift
//  xcReleaseWatcher
//

import Foundation
import ServiceManagement

/// What macOS currently thinks of our login item.
enum LoginItemState {
    /// Registered and allowed to launch at login.
    case enabled
    /// Never registered, or unregistered by us.
    case notRegistered
    /// Registered, but switched off by the user in System Settings. macOS keeps
    /// listing the app under Login Items and launches nothing.
    case requiresApproval
    /// macOS cannot find the bundle the record points at.
    case notFound
}

/// Manages whether the app starts at login.
protocol LoginItemManaging {
    var state: LoginItemState { get }
    /// False when the running bundle is not the installed copy. Registering from
    /// a build directory repoints the login item at a bundle that the next build
    /// deletes, so macOS then lists the app under Login Items and launches
    /// nothing — the original bug. Test runs and Xcode debug runs must never
    /// touch the record.
    var isInstalledCopy: Bool { get }
    func setEnabled(_ enabled: Bool) throws
}

extension LoginItemManaging {
    var isEnabled: Bool { state == .enabled }
}

/// Registers the main app as a login item through ServiceManagement.
struct LoginItemService: LoginItemManaging {
    var isInstalledCopy: Bool {
        Bundle.main.bundleURL.resolvingSymlinksInPath().path.hasPrefix("/Applications/")
    }

    var state: LoginItemState {
        switch SMAppService.mainApp.status {
        case .enabled: .enabled
        case .notRegistered: .notRegistered
        case .requiresApproval: .requiresApproval
        case .notFound: .notFound
        @unknown default: .notRegistered
        }
    }

    /// Registering an already-registered service is how the record is refreshed
    /// after the bundle is replaced or moved — `release.sh` deletes and re-copies
    /// `/Applications/xcReleaseWatcher.app` on every release — so the
    /// "already registered" error is a success, not a failure.
    func setEnabled(_ enabled: Bool) throws {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch let error as NSError where error.code == kSMErrorAlreadyRegistered {
            return
        }
    }
}
