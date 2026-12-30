//
//  AppGroup.swift
//  Stashh
//

import Foundation

/// What the app and its extensions have in common. The names carry the environment's suffix, so they
/// are written once, in the build settings, and read back from each target's Info.plist.
enum AppGroup {
    /// The Keychain group that holds the session.
    static let keychain = value("KeychainAccessGroup")
    /// The group's defaults: small notes from one process to another.
    static var defaults: UserDefaults { UserDefaults(suiteName: identifier) ?? .standard }

    /// Files both can read: the app's copy of the library, for the widgets.
    static var folder: URL {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier) ?? .applicationSupportDirectory
    }

    static let identifier = value("AppGroupIdentifier")

    private static func value(_ key: String) -> String {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String, !value.isEmpty else {
            fatalError("\(key) is missing from the Info.plist of \(Bundle.main.bundleIdentifier ?? "this target").")
        }
        return value
    }
}
