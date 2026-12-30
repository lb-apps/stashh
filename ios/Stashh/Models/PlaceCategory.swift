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

    /// The SF Symbol on the category's pin and sticker. SF Symbols has no cocktail and no bread, so
    /// a bar is a glass (wine's own is the outline) and a bakery its oven.
    var symbol: String {
        switch self {
        case .coffee: "cup.and.heat.waves.fill"
        case .food: "fork.knife"
        case .bar: "wineglass.fill"
        case .rooftop: "building.2.fill"
        case .sweets: "birthday.cake.fill"
        case .bakery: "oven.fill"
        case .wine: "wineglass"
        case .park: "tree.fill"
        case .view: "binoculars.fill"
        case .market: "basket.fill"
        case .other: "storefront.fill"
        }
    }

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
