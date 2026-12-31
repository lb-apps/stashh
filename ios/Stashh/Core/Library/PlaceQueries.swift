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
        let points = Dictionary(grouping: self, by: area).mapValues { $0.compactMap(\.location) }
        return counted(by: area).compactMap { name, count in
            guard let points = points[name], !points.isEmpty else { return nil }
            return Area(name: name, count: count, points: points)
        }
    }
}
