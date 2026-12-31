//
//  AddPlacesResult.swift
//  Stashh
//

import Foundation

/// POST /places: `{ results: [...] }`
struct AddPlacesResult: Decodable, Sendable {
    let results: [AddPlaceResultEntry]
}

struct AddPlaceResultEntry: Codable, Sendable {
    /// The saved place's id, used for everything after this.
    let placeId: String
    let googlePlaceId: String
    /// `false` when the place was already in the library.
    let created: Bool
}
