//
//  MapMove.swift
//  Stashh
//

import MapKit
import SwiftUI

/// What the map is told to do. Two moves to one place are two moves.
struct MapMove: Equatable {
    enum Kind {
        case show(MKCoordinateRegion)
        /// To a place, seen from straight above, without a flight.
        case stand(over: Coordinate)
        /// Flies to a place and circles it.
        case circle(Coordinate)
        /// Flat again with north up: over the place it circles, or where the person took the map.
        case level
    }

    let kind: Kind
    var isAnimated = false
    private let id = UUID()

    static func == (left: MapMove, right: MapMove) -> Bool { left.id == right.id }

    init(_ kind: Kind, isAnimated: Bool = false) {
        self.kind = kind
        self.isAnimated = isAnimated
    }
}
