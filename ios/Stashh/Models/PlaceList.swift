//
//  PlaceList.swift
//  Stashh
//

import Foundation

/// A person's list. Maps to the `ListSummary` backend DTO.
struct PlaceList: Codable, Identifiable, Sendable, Hashable {
    let id: String
    var title: String
    var description: String?
    let emoji: String?
    let coverCategory: PlaceCategory?
    var placeCount: Int
    let createdAt: Date
    let updatedAt: Date
}
