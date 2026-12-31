//
//  RecommendationKind.swift
//  Stashh
//

import Foundation

enum RecommendationKind: String, Codable, Sendable, CaseIterable {
    case dish, drink, cocktail, dessert, activity, ordering, timing, general

    /// A kind this version does not know yet is a plain tip.
    init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = RecommendationKind(rawValue: raw) ?? .general
    }
}
