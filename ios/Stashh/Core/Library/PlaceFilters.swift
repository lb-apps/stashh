//
//  PlaceFilters.swift
//  Stashh
//

import Foundation

/// What the map can be narrowed by.
struct PlaceFilters: Equatable, Sendable {
    var listId: String?
    var category: PlaceCategory?
    var visit: VisitFilter = .all
    /// In metres; `nil` is any distance.
    var distance: Double?

    /// What the distance filter stops at, in metres.
    static let distances: [Double] = [500, 1_000, 2_000, 3_000, 5_000]

    /// The distance as a position among those stops; one past the last is any distance.
    var distanceStop: Double {
        get { Double(distance.flatMap(Self.distances.firstIndex) ?? Self.distances.count) }
        set {
            let index = Int(newValue.rounded())
            distance = Self.distances.indices.contains(index) ? Self.distances[index] : nil
        }
    }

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
