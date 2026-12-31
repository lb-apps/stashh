//
//  RingAnnotation.swift
//  Stashh
//

import MapKit
import SwiftUI

/// Where a walking circle's label sits: on its northern edge.
final class RingAnnotation: NSObject, MKAnnotation {
    let minutes: Int
    let coordinate: CLLocationCoordinate2D

    init(minutes: Int, around here: Coordinate) {
        self.minutes = minutes
        coordinate = here.north(by: WalkingRings.radius(minutes: minutes)).clLocation
    }
}
