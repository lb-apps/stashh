//
//  LibraryDistrict.swift
//  Stashh
//

import Foundation

/// { district, city, place_count }
struct LibraryDistrict: Codable, Sendable, Identifiable, Hashable {
    var id: String { district }
    let district: String
    let city: String?
    let placeCount: Int
}
