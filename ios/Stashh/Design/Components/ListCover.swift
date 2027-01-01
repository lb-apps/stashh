//
//  ListCover.swift
//  Stashh
//

import SwiftUI

/// The photos of a list's first three places, fanned out. A list with fewer has blank cards instead.
struct ListCover: View {
    let list: PlaceList
    /// Newest first.
    let places: [Place]

    private static let front: CGFloat = 58
    private static let back: CGFloat = 52

    private var category: PlaceCategory { list.coverCategory ?? places.first?.categoryGroup ?? .other }

    var body: some View {
        let shown = places.forCover()
        FannedCards(back: Self.back, fan: 19, radius: 15) {
            PlacePhoto(
                url: shown.first?.thumbnailUrl,
                category: shown.first?.categoryGroup ?? category,
                drawnSize: Self.front,
                glyphSize: 24
            )
            .frame(width: Self.front, height: Self.front)
            .clipShape(.rounded(16))
        } left: {
            card(shown.dropFirst().first, blank: AppColor.fill)
        } right: {
            card(shown.dropFirst(2).first, blank: AppColor.fillStrong)
        }
    }

    @ViewBuilder
    private func card(_ place: Place?, blank: Color) -> some View {
        if let place {
            PlacePhoto(url: place.thumbnailUrl, category: place.categoryGroup, drawnSize: Self.back, glyphSize: 20)
        } else {
            blank
        }
    }
}
