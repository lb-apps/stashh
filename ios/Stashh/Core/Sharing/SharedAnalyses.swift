//
//  SharedAnalyses.swift
//  Stashh
//

import Foundation

/// The analyses the share extension started since the app last looked, so the app can say how each
/// one went even when it ended while the app was closed.
struct SharedAnalyses: @unchecked Sendable {
    private static let key = "sharedAnalyses"
    /// `UserDefaults` is thread-safe.
    private let defaults: UserDefaults

    init(defaults: UserDefaults = AppGroup.defaults) {
        self.defaults = defaults
    }

    func add(_ id: String) {
        defaults.set((defaults.stringArray(forKey: Self.key) ?? []) + [id], forKey: Self.key)
    }

    /// Hands them over; the next call starts empty.
    func take() -> Set<String> {
        let ids = Set(defaults.stringArray(forKey: Self.key) ?? [])
        if !ids.isEmpty { defaults.removeObject(forKey: Self.key) }
        return ids
    }
}
