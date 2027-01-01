//
//  MapFlight.swift
//  Stashh
//

import MapKit
import SwiftUI

/// Where the map's camera is at every moment of its way to a place, which it then circles like a
/// drone, or back to a flat map with north up.
///
/// The place ends up above the half-height card: the camera looks at a point in front of it. Card and
/// camera are one movement, so the camera flies on the card's own spring.
struct MapFlight {

    enum Destination: Equatable {
        case around(Coordinate)
        /// - Parameter over: The place to end above; without one the map stays where it is.
        case level(over: Coordinate?)
    }

    let destination: Destination
    let start: MapCamera
    /// Seconds until the camera is there.
    static let duration = Motion.sheetDuration

    /// Close enough for the streets and the buildings around the place.
    static let distance = 1_400.0
    private static let pitch = 55.0
    /// MapKit keeps the map flat from high up; below this the camera may start to tilt.
    private static let tiltDistance = 6_000.0
    /// How far above the middle the place is, as a share of the map's height.
    private static let rise = 0.2
    /// One turn around the place, in seconds.
    private static let lap = 75.0

    init(to destination: Destination, from start: MapCamera) {
        self.destination = destination
        self.start = start
    }

    /// Circling a place goes on until somebody ends it.
    func isOver(after seconds: Double) -> Bool {
        if case .level = destination { seconds >= Self.duration } else { false }
    }

    func camera(after seconds: Double) -> MapCamera {
        switch destination {
        case .around(let place):
            guard seconds > Self.duration else { return approach(to: place, progress: seconds / Self.duration) }
            var camera = approach(to: place, progress: 1)
            camera.heading += 360 * (seconds - Self.duration) / Self.lap
            camera.centerCoordinate = place.clLocation
            camera.centerCoordinate = Self.center(for: camera, share: 1)
            return camera
        case .level(let place):
            return levelled(over: place, progress: min(1, seconds / Self.duration))
        }
    }

    /// The place from straight above, for a map that does not fly.
    static func overhead(_ place: Coordinate, distance: Double) -> MapCamera {
        var camera = MapCamera(centerCoordinate: place.clLocation, distance: min(distance, Self.distance))
        camera.centerCoordinate = center(for: camera, share: 1)
        return camera
    }

    // MARK: Path

    /// The distance shrinks by the same factor at every step and the place moves across the screen
    /// at an even pace, which is what makes a long zoom look steady.
    private func approach(to place: Coordinate, progress: Double) -> MapCamera {
        let eased = Self.ease(progress)
        let closest = min(start.distance, Self.distance)
        let distance = start.distance * pow(closest / start.distance, eased)
        let away = distance / start.distance * (1 - eased)
        let tilt = min(1, max(0, log(Self.tiltDistance / distance) / log(Self.tiltDistance / Self.distance)))
        var camera = MapCamera(
            centerCoordinate: place.clLocation,
            distance: distance,
            // Turning starts with the approach, so there is no moment where one ends and the other begins.
            heading: start.heading + 360 * progress * Self.duration / Self.lap,
            pitch: min(start.pitch + (Self.pitch - start.pitch) * eased, max(start.pitch, Self.pitch * tilt))
        )
        camera.centerCoordinate = Self.center(for: camera, share: eased)
        camera.centerCoordinate.latitude += (start.centerCoordinate.latitude - place.latitude) * away
        camera.centerCoordinate.longitude += (start.centerCoordinate.longitude - place.longitude) * away
        return camera
    }

    private func levelled(over place: Coordinate?, progress: Double) -> MapCamera {
        let eased = Self.ease(progress)
        let from = start.centerCoordinate
        let end = place?.clLocation ?? from
        let north = (start.heading / 360).rounded() * 360
        return MapCamera(
            centerCoordinate: CLLocationCoordinate2D(
                latitude: from.latitude + (end.latitude - from.latitude) * eased,
                longitude: from.longitude + (end.longitude - from.longitude) * eased
            ),
            distance: start.distance,
            heading: start.heading + (north - start.heading) * eased,
            pitch: start.pitch * (1 - eased)
        )
    }

    private static func ease(_ progress: Double) -> Double {
        Motion.sheet.value(target: 1, time: progress * duration) / Motion.sheet.value(target: 1, time: duration)
    }

    /// Where a camera pointed at a place has to look for the place to rise above the middle.
    private static func center(for camera: MapCamera, share: Double) -> CLLocationCoordinate2D {
        let radians = Double.pi / 180
        let pitch = camera.pitch * radians
        let angle = atan(2 * rise * tan(MapCamera.fieldOfView / 2 * radians))
        let meters = camera.distance * (cos(pitch) * tan(pitch + angle) - sin(pitch)) * share
        let place = camera.centerCoordinate
        return CLLocationCoordinate2D(
            latitude: place.latitude - meters * cos(camera.heading * radians) / Coordinate.metersPerDegree,
            longitude: place.longitude - meters * sin(camera.heading * radians)
                / (Coordinate.metersPerDegree * max(0.05, cos(place.latitude * radians)))
        )
    }
}
