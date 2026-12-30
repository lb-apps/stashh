//
//  PlaceCategory.swift
//  Stashh
//

import Foundation

// MARK: - PlaceCategory

/// The backend's `category_group`: every Google type folded into eleven groups.
enum PlaceCategory: String, Codable, Sendable, CaseIterable, Identifiable {
    case coffee, food, bar, rooftop, sweets, bakery, wine, park, view, market
    case other = "default"

    var id: String { rawValue }

    /// A group this version does not know yet is shown as a plain place.
    init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = PlaceCategory(rawValue: raw) ?? .other
    }

    /// The glyph on the category's pin and sticker: the web's Lucide set, so a pin is the same
    /// everywhere (SF Symbols has no croissant, ice cream or cocktail).
    var glyph: String { "Category/\(rawValue)" }

    var label: LocalizedStringResource {
        switch self {
        case .coffee: .categoryCoffee
        case .food: .categoryFood
        case .bar: .categoryBar
        case .rooftop: .categoryRooftop
        case .sweets: .categorySweets
        case .bakery: .categoryBakery
        case .wine: .categoryWine
        case .park: .categoryPark
        case .view: .categoryView
        case .market: .categoryMarket
        case .other: .categoryDefault
        }
    }
}
