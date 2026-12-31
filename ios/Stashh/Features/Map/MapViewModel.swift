//
//  MapViewModel.swift
//  Stashh
//

import MapKit
import Observation

@MainActor
@Observable
final class MapViewModel {

    var filters = PlaceFilters()
    /// The last thing the map was told to do.
    private(set) var move: MapMove?
    /// The middle of the part of the map in view, unless that is too much of the world to be one place.
    private(set) var lookedAt: Coordinate?

    /// The cards along the bottom, in the order they came: walking on does not shuffle them.
    private(set) var nearby: [String] = []
    /// The card in the middle, whose place the map is at.
    var front: String?

    private var isVisiting = false

    /// Around one place, a neighbourhood wide.
    private static let nearbyMeters = 2_500.0
    /// One place and the streets around it.
    private static let placeMeters = 900.0
    /// A big city from edge to edge.
    private static let onePlaceMeters = 120_000.0

    func rested(at center: Coordinate, metersAcross: Double) {
        lookedAt = metersAcross < Self.onePlaceMeters ? center : nil
    }

    // MARK: Nearby cards

    func browse(_ places: [String]) {
        nearby = places
        front = places.first
    }

    /// To the place of the card in the middle; for the first one, with the person in the picture.
    func lookAtFront(_ place: Coordinate, person: Coordinate?) {
        if front == nearby.first, let person {
            frame([person, place])
        } else {
            move = MapMove(.show(MKCoordinateRegion(
                center: place.clLocation, latitudinalMeters: Self.placeMeters, longitudinalMeters: Self.placeMeters
            )), isAnimated: true)
        }
    }

    // MARK: Moves

    func focus(on coordinate: Coordinate) {
        move = MapMove(.show(MKCoordinateRegion(
            center: coordinate.clLocation, latitudinalMeters: Self.nearbyMeters, longitudinalMeters: Self.nearbyMeters
        )), isAnimated: true)
    }

    /// Frames all the points, with room around them.
    func frame(_ points: [Coordinate], animated: Bool = true) {
        guard let region = MKCoordinateRegion(around: points) else { return }
        move = MapMove(.show(region), isAnimated: animated)
    }

    /// Goes to a place and circles it; without motion, the map is simply there.
    func visit(_ place: Coordinate, animated: Bool) {
        isVisiting = animated
        move = MapMove(animated ? .circle(place) : .stand(over: place))
    }

    /// Ends the visit with the map flat again.
    func endVisit() {
        guard isVisiting else { return }
        isVisiting = false
        move = MapMove(.level)
    }
}
