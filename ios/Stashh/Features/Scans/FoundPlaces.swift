//
//  FoundPlaces.swift
//  Stashh
//

import SwiftUI

/// A post's places as the library has them now, in the post's order.
struct FoundPlaces {
    let saved: [Place]
    /// Names of those that are not in the library, as after being removed.
    let missing: [String]

    init(scan: RecognitionSummary, library: [Place]) {
        let byGoogleId = Dictionary(library.compactMap { place in place.googlePlaceId.map { ($0, place) } }) { first, _ in first }
        var saved: [Place] = []
        var missing: [String] = []
        for found in scan.places ?? [] {
            if let place = found.googlePlaceId.flatMap({ byGoogleId[$0] }) {
                if !saved.contains(where: { $0.id == place.id }) { saved.append(place) }
            } else if let name = found.name {
                missing.append(name)
            }
        }
        self.saved = saved
        self.missing = missing
    }
}
