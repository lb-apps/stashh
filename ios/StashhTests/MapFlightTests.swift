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
        let flight = MapFlight(to: .around(place), from: city)
        let first = flight.camera(after: 0)
        #expect(first.centerCoordinate.latitude == 41.0)
        #expect(first.distance == 80_000)
        let last = flight.camera(after: MapFlight.duration)
        // In front of the place, by less than the camera is away from it: the place is above the middle.
        let ahead = CLLocation(latitude: last.centerCoordinate.latitude, longitude: last.centerCoordinate.longitude)
            .distance(from: CLLocation(latitude: place.latitude, longitude: place.longitude))
        #expect(ahead > 100 && ahead < 700)
        #expect(abs(last.distance - MapFlight.distance) < 1e-6)
        #expect(last.pitch > 0)
    }

    @Test("The zoom only ever goes in, and stays flat while it is high up")
    func steady() {
        let flight = MapFlight(to: .around(place), from: city)
        let cameras = stride(from: 0.0, through: 1, by: 0.05).map { flight.camera(after: $0 * MapFlight.duration) }
        #expect(zip(cameras, cameras.dropFirst()).allSatisfy { $0.distance > $1.distance && $0.pitch <= $1.pitch })
        #expect(cameras.filter { $0.distance > 6_000 }.allSatisfy { $0.pitch == 0 })
    }

    @Test("A map that is already closer stays that close")
    func closer() {
        let near = MapCamera(centerCoordinate: place.clLocation, distance: 500)
        let flight = MapFlight(to: .around(place), from: near)
        #expect(flight.camera(after: MapFlight.duration).distance == 500)
    }

    @Test("Once there, it circles the place at the same height, without a jump and without an end")
    func circles() {
        let flight = MapFlight(to: .around(place), from: city)
        let there = flight.camera(after: MapFlight.duration)
        let next = flight.camera(after: MapFlight.duration + 0.001)
        #expect(abs(there.centerCoordinate.latitude - next.centerCoordinate.latitude) < 1e-6)
        #expect(abs(there.centerCoordinate.longitude - next.centerCoordinate.longitude) < 1e-6)
        let later = flight.camera(after: MapFlight.duration + 30)
        #expect(later.heading > there.heading)
        #expect(later.distance == there.distance && later.pitch == there.pitch)
        #expect(!flight.isOver(after: 3_600))
    }

    @Test("Without motion the place is above the middle too, on a flat map")
    func overhead() {
        let camera = MapFlight.overhead(place, distance: 80_000)
        #expect(camera.centerCoordinate.latitude < place.latitude)
        #expect(camera.centerCoordinate.longitude == place.longitude)
        #expect(camera.distance == MapFlight.distance)
        #expect(camera.pitch == 0)
    }

    @Test("Ending turns to north the short way, flat, without moving", arguments: [(20.0, 0.0), (350, 360), (725, 720)])
    func level(heading: Double, north: Double) {
        let start = MapCamera(centerCoordinate: place.clLocation, distance: 1_400, heading: heading, pitch: 55)
        let flight = MapFlight(to: .level(over: nil), from: start)
        let end = flight.camera(after: MapFlight.duration)
        #expect(flight.isOver(after: MapFlight.duration))
        #expect(end.heading == north)
        #expect(end.pitch == 0)
        #expect(end.distance == 1_400)
        #expect(end.centerCoordinate.latitude == place.latitude)
    }

    @Test("After circling a place, the flat map has it in the middle")
    func levelsOverThePlace() {
        let circling = MapFlight(to: .around(place), from: city)
        let start = circling.camera(after: MapFlight.duration + 20)
        let flight = MapFlight(to: .level(over: place), from: start)
        let end = flight.camera(after: MapFlight.duration)
        #expect(abs(end.centerCoordinate.latitude - place.latitude) < 1e-9)
        #expect(abs(end.centerCoordinate.longitude - place.longitude) < 1e-9)
        #expect(end.pitch == 0 && end.heading.truncatingRemainder(dividingBy: 360) == 0)
        #expect(end.distance == start.distance)
    }
}
