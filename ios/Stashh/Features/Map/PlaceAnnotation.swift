//
//  PlaceAnnotation.swift
//  Stashh
//

import MapKit
import SwiftUI

/// A place on the map.
final class PlaceAnnotation: NSObject, MKAnnotation {
    var place: Place
    /// MapKit moves the pin when this changes.
    @objc dynamic var coordinate: CLLocationCoordinate2D

    init(place: Place, at location: Coordinate) {
        self.place = place
        coordinate = location.clLocation
    }
}
