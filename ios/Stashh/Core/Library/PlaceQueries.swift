//
//  PlaceQueries.swift
//  Stashh
//
//  Pure derivations over the person's library, the Swift twin of `web/lib/stashh/selectors.ts`.
//  The whole library is in memory (it is small), so search, filters and "near you" are computed
//  here: no request per keystroke or tap.
//

import Foundation

// MARK: - Order and distance

extension Sequence where Element == Place {
    /// Newest saved first; saves of the same moment keep the order they came in.
    func newestFirst() -> [Place] {
        enumerated()
            .sorted { ($1.element.savedAt, $0.offset) < ($0.element.savedAt, $1.offset) }
            .map(\.element)
    }

    /// Nearest first; places without a location go last. Newest first without an origin.
    func nearestFirst(to origin: Coordinate?) -> [Place] {
        guard let origin else { return newestFirst() }
        return map { ($0, $0.location.map(origin.distance(to:)) ?? .infinity) }
            .sorted { $0.1 < $1.1 }
            .map(\.0)
    }
}

extension Coordinate {
    /// Great-circle distance in metres.
    func distance(to other: Coordinate) -> Double {
        let earth = 6_371_000.0
        let lat1 = latitude * .pi / 180
        let lat2 = other.latitude * .pi / 180
        let dLat = lat2 - lat1
        let dLng = (other.longitude - longitude) * .pi / 180
        let h = pow(sin(dLat / 2), 2) + cos(lat1) * cos(lat2) * pow(sin(dLng / 2), 2)
        return 2 * earth * asin(min(1, sqrt(h)))
    }
}

// MARK: - Search

extension String {
    /// Case- and accent-insensitive key in any script: "Kadıköy" is "kadikoy", "Café" is "cafe".
    var foldedForSearch: String {
        // Turkish dotless ı has no decomposition, so it is folded by hand.
        folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US"))
            .replacing("ı", with: "i")
    }
}

extension Sequence where Element == Place {
    func matching(_ query: String, categoryName: (PlaceCategory) -> String) -> [Place] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines).foldedForSearch
        guard !query.isEmpty else { return Array(self) }
        return filter { place in
            [place.name, place.shortFormattedAddress, place.district, place.city, categoryName(place.categoryGroup)]
                .contains { $0?.foldedForSearch.contains(query) == true }
        }
    }
}

// MARK: - Groups

struct CategoryCount: Identifiable, Hashable, Sendable {
    let category: PlaceCategory
    let count: Int
    var id: PlaceCategory { category }
}

/// A neighbourhood or a city: its name, how many places are saved there, and where they are.
struct Area: Identifiable, Hashable, Sendable {
    let name: String
    let count: Int
    /// At least one.
    let spots: [AreaSpot]
    var id: String { name }
}

/// Where one of an area's places is, and of which kind: what the area's small map shows.
struct AreaSpot: Hashable, Sendable {
    let location: Coordinate
    let category: PlaceCategory
}

extension Sequence where Element == Place {
    /// Largest first; equal ones in the order they first appear.
    func counted<Key: Hashable>(by key: (Place) -> Key?) -> [(key: Key, count: Int)] {
        var counts: [Key: (order: Int, count: Int)] = [:]
        for place in self {
            guard let key = key(place) else { continue }
            let order = counts.count
            counts[key, default: (order, 0)].count += 1
        }
        return counts
            .sorted { ($1.value.count, $0.value.order) < ($0.value.count, $1.value.order) }
            .map { ($0.key, $0.value.count) }
    }

    func categories() -> [CategoryCount] {
        counted(by: \.categoryGroup).map { CategoryCount(category: $0.key, count: $0.count) }
    }

    /// Areas that can be drawn on a map: at least one of their places has a location.
    func areas(by area: (Place) -> String?) -> [Area] {
        let spots = Dictionary(grouping: self, by: area).mapValues { places in
            places.compactMap { place in place.location.map { AreaSpot(location: $0, category: place.categoryGroup) } }
        }
        return counted(by: area).compactMap { name, count in
            guard let spots = spots[name], !spots.isEmpty else { return nil }
            return Area(name: name, count: count, spots: spots)
        }
    }
}

// MARK: - Map filters

enum VisitFilter: String, CaseIterable, Identifiable, Sendable {
    case all, toGo, been
    var id: Self { self }

    func includes(_ place: Place) -> Bool {
        switch self {
        case .all: true
        case .toGo: place.visitedAt == nil
        case .been: place.visitedAt != nil
        }
    }
}

/// What the map can be narrowed by.
struct PlaceFilters: Equatable, Sendable {
    var listId: String?
    var category: PlaceCategory?
    var visit: VisitFilter = .all
    /// In metres; `nil` is any distance.
    var distance: Double?

    static let distances: [Double] = [1_000, 3_000]

    var isActive: Bool { self != PlaceFilters() }

    func apply(to places: [Place], origin: Coordinate?) -> [Place] {
        guard isActive else { return places }
        return places.filter { place in
            if let listId, !place.listIds.contains(listId) { return false }
            if let category, place.categoryGroup != category { return false }
            if !visit.includes(place) { return false }
            if let distance {
                guard let origin, let location = place.location, origin.distance(to: location) < distance else { return false }
            }
            return true
        }
    }
}

// MARK: - Page filters

/// What a page of places (a category's, the newest saves) can be narrowed by. Empty is "any".
struct GridFilters: Equatable, Sendable {
    var categories: Set<PlaceCategory> = []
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
                && (districts.isEmpty || place.district.map(districts.contains) == true)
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

            let districts = places.counted(by: \.district)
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
