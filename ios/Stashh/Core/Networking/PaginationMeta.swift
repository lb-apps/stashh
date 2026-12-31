//
//  PaginationMeta.swift
//  Stashh
//

import Foundation

struct PaginationMeta: Decodable {
    let limit: Int
    let nextCursor: String?
    let hasMore: Bool
}
