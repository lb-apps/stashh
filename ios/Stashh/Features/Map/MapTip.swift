//
//  MapTip.swift
//  Stashh
//

/// One of a place's tips, said over its pin.
struct MapTip: Equatable {
    let placeId: String
    let tip: VenueRecommendation
}
