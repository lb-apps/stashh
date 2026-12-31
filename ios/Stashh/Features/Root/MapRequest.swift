//
//  MapRequest.swift
//  Stashh
//

import SwiftUI

/// What another screen asks the map to show.
struct MapRequest: Equatable {
    enum Frame: Equatable {
        /// Around the person.
        case nearby
        /// All of these.
        case points([Coordinate])
    }

    let frame: Frame
    var filters = PlaceFilters()
    /// Places to go through one by one, as cards along the bottom of the map.
    var cards: [String] = []
}
