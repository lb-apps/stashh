//
//  Library.swift
//  Stashh
//
//  Maps to the `LibrarySummaryData` backend DTO from GET /library.
//  Response shape: { districts, categories, lists, total_saved_count }

import Foundation

struct Library: Codable, Sendable {
    let districts: [LibraryDistrict]
    let categories: [LibraryCategory]
    let lists: [LibraryList]
    let totalSavedCount: Int
}
