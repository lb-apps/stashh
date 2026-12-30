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
    var filters = PlaceFilters()
    private(set) var pins: [MapPin] = []
    private(set) var pinScale = 0.65

    private var region: MKCoordinateRegion?
    private var width = 0.0

    /// Around one place, a neighbourhood wide.
    private static let nearbyMeters = 2_500.0
    private static let smallestSpan = 0.008

    // MARK: Camera

    func cameraMoved(to region: MKCoordinateRegion, width: Double) {
        self.region = region
        self.width = width
    }

    func focus(on coordinate: Coordinate) {
        camera = .region(MKCoordinateRegion(
            center: coordinate.clLocation, latitudinalMeters: Self.nearbyMeters, longitudinalMeters: Self.nearbyMeters
        ))
    }

    /// Moves a pin into the upper half of the map when the half-height sheet would cover it.
    func liftAboveSheet(_ coordinate: Coordinate) {
        guard let region else { return }
        let fromTop = 0.5 - (coordinate.latitude - region.center.latitude) / region.span.latitudeDelta
        guard fromTop > 0.4 else { return }
        camera = .region(MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: coordinate.latitude - region.span.latitudeDelta * 0.25, longitude: region.center.longitude
            ),
            span: region.span
        ))
    }

    /// Frames all the points, with room around them.
    func frame(_ points: [Coordinate]) {
        guard let region = Self.region(around: points) else { return }
        camera = .region(region)
    }

    static func region(around points: [Coordinate]) -> MKCoordinateRegion? {
        guard let first = points.first else { return nil }
        var low = first
        var high = first
        for point in points {
            low = Coordinate(latitude: min(low.latitude, point.latitude), longitude: min(low.longitude, point.longitude))
            high = Coordinate(latitude: max(high.latitude, point.latitude), longitude: max(high.longitude, point.longitude))
        }
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: (low.latitude + high.latitude) / 2, longitude: (low.longitude + high.longitude) / 2
            ),
            span: MKCoordinateSpan(
                latitudeDelta: max(smallestSpan, (high.latitude - low.latitude) * 1.4),
                longitudeDelta: max(smallestSpan, (high.longitude - low.longitude) * 1.4)
            )
        )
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
}
