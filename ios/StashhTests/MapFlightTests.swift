//
//  MapFlightTests.swift
//  StashhTests
//

import CoreLocation
import MapKit
import SwiftUI
import Testing
@testable import Stashh

@Suite("Map flight")
struct MapFlightTests {
    private let place = Coordinate(latitude: 41.1106, longitude: 29.0322)
    private let city = MapCamera(
        centerCoordinate: CLLocationCoordinate2D(latitude: 41.0, longitude: 28.9), distance: 80_000, heading: 30, pitch: 0
    )

    @Test("Starts where the camera is and ends tilted over the place")
    func approach() {
        let flight = MapFlight(to: .around(place), altitude: city.distance)
        let first = flight.camera(at: 0, from: city)
        #expect(first.centerCoordinate.latitude == 41.0)
        #expect(first.distance == 80_000)
        let last = flight.camera(at: 1, from: city)
        // In front of the place, by less than the camera is away from it: the place is above the middle.
        let ahead = CLLocation(latitude: last.centerCoordinate.latitude, longitude: last.centerCoordinate.longitude)
            .distance(from: CLLocation(latitude: place.latitude, longitude: place.longitude))
        #expect(ahead > 100 && ahead < 700)
        #expect(abs(last.distance - MapFlight.distance) < 1e-6)
        #expect(last.pitch > 0)
    }

    @Test("The zoom only ever goes in, and stays flat while it is high up")
    func steady() {
        let flight = MapFlight(to: .around(place), altitude: city.distance)
        let cameras = stride(from: 0.0, through: 1, by: 0.05).map { flight.camera(at: $0, from: city) }
        #expect(zip(cameras, cameras.dropFirst()).allSatisfy { $0.distance > $1.distance && $0.pitch <= $1.pitch })
        #expect(cameras.filter { $0.distance > 6_000 }.allSatisfy { $0.pitch == 0 })
    }

    @Test("A map that is already closer stays that close")
    func closer() {
        let near = MapCamera(centerCoordinate: place.clLocation, distance: 500)
        #expect(MapFlight(to: .around(place), altitude: 500).camera(at: 1, from: near).distance == 500)
    }

    @Test("Without motion the place is above the middle too, on a flat map")
    func overhead() {
        let camera = MapFlight.overhead(place, altitude: 80_000)
        #expect(camera.centerCoordinate.latitude < place.latitude)
        #expect(camera.centerCoordinate.longitude == place.longitude)
        #expect(camera.distance == MapFlight.distance)
        #expect(camera.pitch == 0)
    }

    @Test("Ending turns to north the short way, flat, without moving", arguments: [(20.0, 0.0), (350, 360), (725, 720)])
    func level(heading: Double, north: Double) {
        let start = MapCamera(centerCoordinate: place.clLocation, distance: 1_400, heading: heading, pitch: 55)
        let end = MapFlight(to: .level, altitude: 1_400).camera(at: 1, from: start)
        #expect(end.heading == north)
        #expect(end.pitch == 0)
        #expect(end.distance == 1_400)
        #expect(end.centerCoordinate.latitude == place.latitude)
    }
}
