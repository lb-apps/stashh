//
//  SpotlightChanges.swift
//  Stashh
//

/// What Spotlight has and what the library has now, told apart by a fingerprint of what is shown.
struct SpotlightChanges: Equatable {
    /// New, or shown differently.
    let changed: Set<String>
    let gone: Set<String>

    init(indexed: [String: String], current: [String: String]) {
        changed = Set(current.filter { indexed[$0.key] != $0.value }.keys)
        gone = Set(indexed.keys).subtracting(current.keys)
    }
}
