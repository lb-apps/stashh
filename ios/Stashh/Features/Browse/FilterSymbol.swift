//
//  FilterSymbol.swift
//  Stashh
//

import SwiftUI

/// What each filter looks like, in the colours its symbol comes with.
enum FilterSymbol {
    case openNow, category, country, district, price, rating, visit

    var name: String {
        switch self {
        case .openNow: "clock"
        case .category: "square.grid.2x2.fill"
        case .country: "globe.europe.africa.fill"
        case .district: "mappin.and.ellipse"
        case .price: "banknote.fill"
        case .rating: "star.fill"
        case .visit: "checkmark.circle.fill"
        }
    }

    /// For the symbols, or the parts of one, that have no colour of their own.
    var tint: Color {
        switch self {
        case .category: AppColor.accent
        case .price: AppColor.money
        case .openNow, .country, .district, .rating, .visit: AppColor.textPrimary
        }
    }
}
