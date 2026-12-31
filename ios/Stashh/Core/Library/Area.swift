//
//  Area.swift
//  Stashh
//

import Foundation

/// A neighbourhood or a city: its name and where its places are.
struct Area: Identifiable, Hashable, Sendable {
    let name: String
    let count: Int
    /// At least one.
    let points: [Coordinate]
    var id: String { name }
}
