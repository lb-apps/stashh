//
//  LibraryList.swift
//  Stashh
//

import Foundation

/// Lightweight list summary inside the library response.
/// { id, title, emoji, place_count }
struct LibraryList: Codable, Sendable, Identifiable, Hashable {
    let id: String
    let title: String
    let emoji: String?
    let placeCount: Int
}
