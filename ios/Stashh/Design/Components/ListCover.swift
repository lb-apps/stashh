//
//  ListCover.swift
//  Stashh
//

import SwiftUI

/// The newest place's photo on top, two cards fanned out behind it.
struct ListCover: View {
    let list: PlaceList
    let places: [Place]

    private var category: PlaceCategory { list.coverCategory ?? places.first?.categoryGroup ?? .other }

    var body: some View {
        FannedCards(back: 58, fan: 14, radius: 16) {
            PlacePhoto(
                url: places.first { $0.thumbnailUrl != nil }?.thumbnailUrl,
                category: category,
                drawnSize: 62,
                glyphSize: 24
            )
            .frame(width: 62, height: 62)
            .clipShape(.rounded(17))
        }
    }
}
