//
//  GridFilters.swift
//  Stashh
//

import Foundation

/// What a page of places (a category's, the newest saves) can be narrowed by. Empty is "any".
struct GridFilters: Equatable, Sendable {
    var categories: Set<PlaceCategory> = []
    /// Neighbourhoods, and cities where there are none.
    var districts: Set<String> = []
    var openNow = false
    var prices: Set<Int> = []
    var minRating: Double?
    var visit: VisitFilter = .all

    static let ratingFloors: [Double] = [4, 4.5]

    var isActive: Bool { self != GridFilters() }

    func apply(to places: [Place], now: Date) -> [Place] {
        guard isActive else { return places }
        return places.filter { place in
            (categories.isEmpty || categories.contains(place.categoryGroup))
                && (districts.isEmpty || place.area.map(districts.contains) == true)
                && (!openNow || place.isOpen(at: now) == true)
                && (prices.isEmpty || place.priceLevel.map(prices.contains) == true)
                && (minRating.map { floor in (place.rating ?? 0) >= floor } ?? true)
                && visit.includes(place)
        }
    }

    /// What a page's places offer to filter by. A filter shows only when some setting of it would
    /// narrow them.
    struct Options: Equatable, Sendable {
        let categories: [PlaceCategory]
        let districts: [String]
        let openNow: Bool
        let prices: [Int]
        let rating: Bool
        let visit: Bool

        init(places: [Place], now: Date) {
            func narrows(_ count: Int) -> Bool { count > 0 && count < places.count }

            let categories = places.categories().map(\.category)
            self.categories = categories.count > 1 ? categories : []

            let districts = places.counted(by: \.area)
            let located = districts.reduce(0) { $0 + $1.count }
            self.districts = districts.count > 1 || narrows(located) ? districts.map(\.key) : []

            openNow = places.contains { $0.isOpen(at: now) != nil }

            let levels = Set(places.map(\.priceLevel))
            prices = levels.count > 1 ? levels.compactMap(\.self).sorted() : []

            rating = GridFilters.ratingFloors.contains { floor in
                narrows(places.count { ($0.rating ?? 0) >= floor })
            }
            visit = narrows(places.count { $0.visitedAt != nil })
        }
    }
}
