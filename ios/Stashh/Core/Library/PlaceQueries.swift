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

    /// Within a walk, nearest first.
    func nearby(_ origin: Coordinate) -> [Place] {
        filter { $0.location.map(origin.distance(to:)).map { $0 <= Coordinate.walkMeters } ?? false }
            .nearestFirst(to: origin)
    }
}

extension Coordinate {
    /// As far as "near you" goes: about 25 minutes on foot.
    static let walkMeters = 2_000.0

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

extension Sequence where Element == Place {
    /// The three that stand for a list: the first ones with a photo, then the first without.
    func forCover() -> [Place] {
        let (with, without) = reduce(into: ([Place](), [Place]())) { sides, place in
            if place.thumbnailUrl != nil { sides.0.append(place) } else { sides.1.append(place) }
        }
        return Array((with + without).prefix(3))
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

extension String {
    /// Whether a name is the one typed, whole or in part, give or take a letter: places are stored under
    /// their local names, so "Atina" has to find "Athina".
    func isNamed(like query: String) -> Bool {
        let key = query.trimmingCharacters(in: .whitespacesAndNewlines).foldedForSearch
        let name = foldedForSearch
        if name.contains(key) { return true }
        // Shorter words are a letter away from too much.
        guard key.count >= 4 else { return false }
        return name.split(whereSeparator: \.isWhitespace).contains { word in
            (key.count - 1...key.count + 1).contains { word.prefix($0).isOneLetterAway(from: key) }
        }
    }
}

private extension Substring {
    /// One letter more, less or different.
    func isOneLetterAway(from other: String) -> Bool {
        let (short, long) = count <= other.count ? (Array(self), Array(other)) : (Array(other), Array(self))
        guard long.count - short.count <= 1 else { return false }
        let same = zip(short, long).prefix { $0 == $1 }.count
        return short.dropFirst(long.count == short.count ? same + 1 : same) == long.dropFirst(same + 1)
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
        let places = Dictionary(grouping: self, by: area)
        return counted(by: area).compactMap { name, count in
            guard let places = places[name] else { return nil }
            let points = places.compactMap(\.location)
            guard !points.isEmpty else { return nil }
            return Area(
                name: name, count: count, points: points,
                country: places.counted(by: \.country).first?.key, cities: Set(places.compactMap(\.city))
            )
        }
    }
}

extension Sequence where Element == Area {
    /// The countries they are in, the one with the most of them first.
    func countries() -> [String] {
        var counts: [String: (order: Int, count: Int)] = [:]
        for country in compactMap(\.country) {
            let order = counts.count
            counts[country, default: (order, 0)].count += 1
        }
        return counts.sorted { ($1.value.count, $0.value.order) < ($0.value.count, $1.value.order) }.map(\.key)
    }

    /// By their own name, their city's or their country's, whichever the person types.
    func matching(_ query: String, in countries: Set<String> = [], countryName: (String) -> String) -> [Area] {
        filter { area in
            guard countries.isEmpty || area.country.map(countries.contains) == true else { return false }
            guard !query.allSatisfy(\.isWhitespace) else { return true }
            let names = [area.name, area.country, area.country.map(countryName)].compactMap(\.self) + area.cities
            return names.contains { $0.isNamed(like: query) }
        }
    }
}
