//
//  MapGeometry.swift
//  Stashh
//

import MapKit
import SwiftUI

extension Coordinate {
    /// Along a meridian.
    static let metersPerDegree = 111_320.0

    var clLocation: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    init(_ location: CLLocationCoordinate2D) {
        self.init(latitude: location.latitude, longitude: location.longitude)
    }

    /// The point this many metres straight north.
    func north(by meters: Double) -> Coordinate {
        Coordinate(latitude: latitude + meters / Self.metersPerDegree, longitude: longitude)
    }
}

extension MKCoordinateRegion {
    /// A few streets: what one place alone is shown with.
    private static let streets = 0.008

    /// Frames all the points, with room around them.
    /// - Parameter smallestSpan: In degrees; how close the map may go.
    init?(around points: [Coordinate], smallestSpan: Double = streets) {
        guard let first = points.first else { return nil }
        var low = first
        var high = first
        for point in points {
            low = Coordinate(latitude: min(low.latitude, point.latitude), longitude: min(low.longitude, point.longitude))
            high = Coordinate(latitude: max(high.latitude, point.latitude), longitude: max(high.longitude, point.longitude))
        }
        self.init(
            center: CLLocationCoordinate2D(
                latitude: (low.latitude + high.latitude) / 2, longitude: (low.longitude + high.longitude) / 2
            ),
            span: MKCoordinateSpan(
                latitudeDelta: max(smallestSpan, (high.latitude - low.latitude) * 1.4),
                longitudeDelta: max(smallestSpan, (high.longitude - low.longitude) * 1.4)
            )
        )
    }
}

extension MKMapRect {
    init(_ region: MKCoordinateRegion) {
        let halfHeight = region.span.latitudeDelta / 2
        let halfWidth = region.span.longitudeDelta / 2
        let corners = [-1.0, 1.0].map { side in
            MKMapPoint(CLLocationCoordinate2D(
                latitude: region.center.latitude - side * halfHeight, longitude: region.center.longitude + side * halfWidth
            ))
        }
        self.init(x: corners[0].x, y: corners[0].y, width: corners[1].x - corners[0].x, height: corners[1].y - corners[0].y)
    }
}

extension MapCamera {
    /// The height of MapKit's camera's view, in degrees.
    static let fieldOfView = 30.0

    init(_ camera: MKMapCamera) {
        self.init(
            centerCoordinate: camera.centerCoordinate,
            distance: camera.centerCoordinateDistance,
            heading: camera.heading,
            pitch: camera.pitch
        )
    }

    var mkCamera: MKMapCamera {
        let turned = heading.truncatingRemainder(dividingBy: 360)
        return MKMapCamera(
            lookingAtCenter: centerCoordinate,
            fromDistance: distance,
            pitch: pitch,
            heading: turned < 0 ? turned + 360 : turned
        )
    }

    /// How much ground the map shows from side to side, in metres. A tilted camera sees farther.
    /// - Parameter aspect: The map's width over its height.
    func metersAcross(aspect: Double) -> Double {
        let radians = Double.pi / 180
        return 2 * distance * tan(Self.fieldOfView / 2 * radians) * aspect / max(0.2, cos(pitch * radians))
    }

    /// The same in degrees of longitude.
    func longitudeSpan(aspect: Double) -> Double {
        metersAcross(aspect: aspect)
            / (Coordinate.metersPerDegree * max(0.05, cos(centerCoordinate.latitude * .pi / 180)))
    }
}
