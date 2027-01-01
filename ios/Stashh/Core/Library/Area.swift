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
    /// As it is stored, in English; `nil` where Google names none.
    let country: String?
    /// The cities its places are in.
    let cities: Set<String>
    var id: String { name }
}
