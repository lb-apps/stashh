//
//  SavedPlaceListData.swift
//  Stashh
//

import Foundation

/// GET /places: `{ items, total_count }`
struct SavedPlaceListData: Decodable, Sendable {
    let items: [Place]
    let totalCount: Int
}
