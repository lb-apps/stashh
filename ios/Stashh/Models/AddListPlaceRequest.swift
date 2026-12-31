//
//  AddListPlaceRequest.swift
//  Stashh
//

import Foundation

/// POST /lists/:id/places
struct AddListPlaceRequest: Encodable, Sendable {
    let placeId: String
}
