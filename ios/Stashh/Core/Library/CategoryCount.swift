//
//  CategoryCount.swift
//  Stashh
//

import Foundation

struct CategoryCount: Identifiable, Hashable, Sendable {
    let category: PlaceCategory
    let count: Int
    var id: PlaceCategory { category }
}
