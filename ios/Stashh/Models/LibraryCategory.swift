//
//  LibraryCategory.swift
//  Stashh
//

import Foundation

/// { category, place_count }
struct LibraryCategory: Codable, Sendable, Identifiable, Hashable {
    var id: String { category }
    let category: String
    let placeCount: Int
}
