//
//  ListPlaceItem.swift
//  Stashh
//
//  Maps to the backend DTOs of GET and POST /lists/{listId}/places.
//

import Foundation

struct ListPlaceItem: Codable, Identifiable, Sendable, Hashable {
    /// The junction row's id, used to take the place out of the list.
    let listPlaceId: String
    let placeId: String
    let createdAt: Date
    let place: Place

    var id: String { listPlaceId }
}

/// POST /lists/{listId}/places
struct AddListPlaceResult: Codable, Sendable {
    let listPlaceId: String
    let listId: String
    let placeId: String
    let createdAt: Date
}
