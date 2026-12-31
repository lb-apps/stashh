//
//  AddListPlaceResult.swift
//  Stashh
//

import Foundation

/// POST /lists/{listId}/places
struct AddListPlaceResult: Codable, Sendable {
    let listPlaceId: String
    let listId: String
    let placeId: String
    let createdAt: Date
}
