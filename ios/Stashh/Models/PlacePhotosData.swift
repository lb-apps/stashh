//
//  PlacePhotosData.swift
//  Stashh
//

import Foundation

/// GET /places/photos/:id: a page of photo URLs and how many the place has.
struct PlacePhotosData: Codable, Sendable {
    let urls: [String]
    let total: Int
}
