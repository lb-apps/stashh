//
//  MapViewModel.swift
//  Stashh
//

import MapKit
import Observation
import SwiftUI

@MainActor
@Observable
final class MapViewModel {

    var camera: MapCameraPosition = .automatic
    private(set) var flight: MapFlight?
    var filters = PlaceFilters()
    private(set) var pins: [MapPin] = []
    private(set) var pinScale = 0.65
    /// The circles around the person, in minutes on foot.
    private(set) var rings: [Int] = []

    /// The middle of the part of the map in view, unless that is too much of the world to be one place.
    var lookedAt: Coordinate? {
        guard let region, metersAcross(region) < Self.onePlaceMeters else { return nil }
        return Coordinate(latitude: region.center.latitude, longitude: region.center.longitude)
    }

    private var region: MKCoordinateRegion?
    private var altitude = MapFlight.distance
    private var width = 0.0

    /// Around one place, a neighbourhood wide.
    private static let nearbyMeters = 2_500.0
    /// A big city from edge to edge.
    private static let onePlaceMeters = 120_000.0

    // MARK: Camera

    func cameraMoved(to context: MapCameraUpdateContext, width: Double) {
        region = context.region
        altitude = context.camera.distance
        self.width = width
    }

    func focus(on coordinate: Coordinate) {
        camera = .region(MKCoordinateRegion(
            center: coordinate.clLocation, latitudinalMeters: Self.nearbyMeters, longitudinalMeters: Self.nearbyMeters
        ))
    }

    /// Goes to a place and circles it; without motion, the map is simply there.
    func visit(_ place: Coordinate, animated: Bool) {
        if animated {
            flight = MapFlight(to: .around(place), altitude: altitude)
        } else {
            camera = .camera(MapFlight.overhead(place, altitude: altitude))
        }
    }

    /// Ends the visit where the camera is, with the map flat again.
    func endVisit() {
        guard flight != nil else { return }
        flight = MapFlight(to: .level, altitude: altitude)
    }

    /// The map reports a camera only once it rests, which one circling a place never does.
    func arrive() {
        guard case .around(let place) = flight?.destination else { return }
        altitude = min(altitude, MapFlight.distance)
        region = MKCoordinateRegion(
            center: place.clLocation, latitudinalMeters: MapFlight.distance, longitudinalMeters: MapFlight.distance
        )
    }

    /// Frames all the points, with room around them.
    func frame(_ points: [Coordinate]) {
        guard let region = MKCoordinateRegion(around: points) else { return }
        camera = .region(region)
    }

    // MARK: Pins

    func layOut(_ places: [Place], selected: String?) {
        guard let region else { return }
        let next = PinLayout.pins(
            for: places,
            center: Coordinate(latitude: region.center.latitude, longitude: region.center.longitude),
            span: (region.span.latitudeDelta, region.span.longitudeDelta),
            width: width,
            selected: selected
        )
        if next != pins { pins = next }
        let scale = PinLayout.scale(longitudeSpan: region.span.longitudeDelta)
        // Small steps would redraw every pin for a change nobody sees.
        if abs(scale - pinScale) > 0.02 { pinScale = scale }
    }

    // MARK: Rings

    func layOutRings() {
        guard let region else { return }
        let next = WalkingRings.minutes(width: metersAcross(region))
        if next != rings { rings = next }
    }

    private func metersAcross(_ region: MKCoordinateRegion) -> Double {
        let west = CLLocation(latitude: region.center.latitude, longitude: region.center.longitude - region.span.longitudeDelta / 2)
        let east = CLLocation(latitude: region.center.latitude, longitude: region.center.longitude + region.span.longitudeDelta / 2)
        return east.distance(from: west)
    }
}
