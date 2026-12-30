//
//  MapGeometry.swift
//  Stashh
//

import MapKit

extension Coordinate {
    var clLocation: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// The point this many metres straight north.
    func north(by meters: Double) -> Coordinate {
        let metersPerDegree = 111_320.0
        return Coordinate(latitude: latitude + meters / metersPerDegree, longitude: longitude)
    }
}

extension MKCoordinateRegion {
    /// A few streets: what one place alone is shown with.
    private static let smallestSpan = 0.008

    /// Frames all the points, with room around them.
    init?(around points: [Coordinate]) {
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
                latitudeDelta: max(Self.smallestSpan, (high.latitude - low.latitude) * 1.4),
                longitudeDelta: max(Self.smallestSpan, (high.longitude - low.longitude) * 1.4)
            )
        )
    }
}
