//
//  MapFlight.swift
//  Stashh
//

import MapKit
import SwiftUI

/// Where the map's camera is going: to a place, which it then circles like a drone, or back to a
/// flat map with north up.
///
/// The place ends up above the half-height card. The map's insets could say that, but while a
/// flight is on, any change to them throws the camera to where the flight ends; so the camera looks
/// at a point in front of the place instead.
struct MapFlight: Equatable {

    enum Destination: Equatable {
        case around(Coordinate)
        case level
    }

    let destination: Destination
    /// Until the camera is there; longer for a longer way.
    let duration: Double
    /// Two flights to one place are two flights.
    private let id = UUID()

    /// Close enough for the streets and the buildings around the place.
    static let distance = 1_400.0
    private static let pitch = 55.0
    /// MapKit keeps the map flat from high up; below this the camera may start to tilt.
    private static let tiltDistance = 6_000.0
    /// How far above the middle the place is, as a share of the map's height.
    private static let rise = 0.2
    /// The height of MapKit's camera's view, in degrees.
    private static let fieldOfView = 30.0
    /// One turn around the place.
    private static let lap = 75.0
    /// Nobody keeps a card open for longer.
    private static let laps = 8
    private static let approachSteps = 24
    private static let stepsPerLap = 120

    /// - Parameter altitude: How far the camera is from what it looks at now.
    init(to destination: Destination, altitude: Double) {
        self.destination = destination
        duration = switch destination {
        case .around: min(2.2, 1 + 0.2 * max(0, log2(altitude / Self.distance)))
        case .level: 0.6
        }
    }

    // MARK: Path

    /// The camera at a moment of the approach, from 0 to 1. The distance shrinks by the same factor
    /// at every step and the place moves across the screen at an even pace, which is what makes a
    /// long zoom look steady.
    func camera(at progress: Double, from start: MapCamera) -> MapCamera {
        let eased = progress * progress * (3 - 2 * progress)
        switch destination {
        case .around(let place):
            let closest = min(start.distance, Self.distance)
            let distance = start.distance * pow(closest / start.distance, eased)
            let away = distance / start.distance * (1 - eased)
            let tilt = min(1, max(0, log(Self.tiltDistance / distance) / log(Self.tiltDistance / Self.distance)))
            var camera = MapCamera(
                centerCoordinate: place.clLocation,
                distance: distance,
                // Turning starts with the approach, so there is no moment where one ends and the other begins.
                heading: start.heading + 360 * progress * duration / Self.lap,
                pitch: min(start.pitch + (Self.pitch - start.pitch) * eased, max(start.pitch, Self.pitch * tilt))
            )
            camera.centerCoordinate = Self.center(for: camera, share: eased)
            camera.centerCoordinate.latitude += (start.centerCoordinate.latitude - place.latitude) * away
            camera.centerCoordinate.longitude += (start.centerCoordinate.longitude - place.longitude) * away
            return camera
        case .level:
            let north = (start.heading / 360).rounded() * 360
            return MapCamera(
                centerCoordinate: start.centerCoordinate,
                distance: start.distance,
                heading: start.heading + (north - start.heading) * eased,
                pitch: start.pitch * (1 - eased)
            )
        }
    }

    /// The place from straight above, for a map that does not fly.
    static func overhead(_ place: Coordinate, altitude: Double) -> MapCamera {
        var camera = MapCamera(centerCoordinate: place.clLocation, distance: min(altitude, distance))
        camera.centerCoordinate = center(for: camera, share: 1)
        return camera
    }

    /// The camera after some turns around the place.
    private func camera(afterLaps turns: Double, from arrival: MapCamera, place: Coordinate) -> MapCamera {
        var camera = arrival
        camera.heading += 360 * turns
        camera.centerCoordinate = place.clLocation
        camera.centerCoordinate = Self.center(for: camera, share: 1)
        return camera
    }

    /// Where a camera pointed at a place has to look for the place to rise above the middle.
    private static func center(for camera: MapCamera, share: Double) -> CLLocationCoordinate2D {
        let radians = Double.pi / 180
        let pitch = camera.pitch * radians
        let angle = atan(2 * rise * tan(fieldOfView / 2 * radians))
        let meters = camera.distance * (cos(pitch) * tan(pitch + angle) - sin(pitch)) * share
        let place = camera.centerCoordinate
        let metersPerDegree = 111_320.0
        return CLLocationCoordinate2D(
            latitude: place.latitude - meters * cos(camera.heading * radians) / metersPerDegree,
            longitude: place.longitude
                - meters * sin(camera.heading * radians) / (metersPerDegree * max(0.05, cos(place.latitude * radians)))
        )
    }

    // MARK: Keyframes

    @KeyframesBuilder<MapCamera>
    func keyframes(from start: MapCamera) -> some Keyframes<MapCamera> {
        let path = path(from: start)
        KeyframeTrack(\MapCamera.centerCoordinate) {
            for stop in path { LinearKeyframe(stop.camera.centerCoordinate, duration: stop.duration) }
        }
        KeyframeTrack(\MapCamera.distance) {
            for stop in path { LinearKeyframe(stop.camera.distance, duration: stop.duration) }
        }
        KeyframeTrack(\MapCamera.pitch) {
            for stop in path { LinearKeyframe(stop.camera.pitch, duration: stop.duration) }
        }
        KeyframeTrack(\MapCamera.heading) {
            for stop in path { LinearKeyframe(stop.camera.heading, duration: stop.duration) }
        }
    }

    private func path(from start: MapCamera) -> [(camera: MapCamera, duration: Double)] {
        let approach = (1...Self.approachSteps).map { step in
            (camera(at: Double(step) / Double(Self.approachSteps), from: start), duration / Double(Self.approachSteps))
        }
        guard case .around(let place) = destination, let arrival = approach.last?.0 else { return approach }
        let turns = (1...Self.stepsPerLap * Self.laps).map { step in
            (
                camera(afterLaps: Double(step) / Double(Self.stepsPerLap), from: arrival, place: place),
                Self.lap / Double(Self.stepsPerLap)
            )
        }
        return approach + turns
    }
}
