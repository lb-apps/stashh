//
//  VenueRecommendation.swift
//  Stashh
//

import Foundation

/// A tip the video gave about the place.
struct VenueRecommendation: Codable, Sendable, Hashable {
    let summary: String
    let kind: RecommendationKind
}
