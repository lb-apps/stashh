//
//  Me.swift
//  Stashh
//

import Foundation

/// GET /me
struct Me: Codable, Sendable, Hashable {
    let userId: String
    let displayName: String?
    let instagramUsername: String?
    /// The photo they gave their account.
    let photoUrl: String?
    let createdAt: Date
    let savedCount: Int
}
