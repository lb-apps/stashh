//
//  PaginatedResponse.swift
//  Stashh
//

import Foundation

/// Wraps a decoded payload together with pagination info for cursor-based pagination.
struct PaginatedResponse<T: Sendable>: Sendable {
    let data: T
    let pagination: PaginationMeta?
}
