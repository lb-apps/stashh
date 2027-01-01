//
//  PlaceTile.swift
//  Stashh
//

import SwiftUI

/// Two to a row: a square photo with the category sticker and the open sign, and the caption under it.
struct PlaceTile: View {
    let place: Place
    var known: PlaceMeta.Known?
    let action: () -> Void

    @Environment(\.locale) private var locale
    @Environment(LocationStore.self) private var location

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Spacing.md) {
                PlacePhoto(url: place.thumbnailUrl, category: place.categoryGroup, drawnSize: 220)
                    .aspectRatio(1, contentMode: .fit)
                    .clipShape(.rounded(Radius.cta))
                    .background {
                        RoundedRectangle(cornerRadius: Radius.cta).fill(AppColor.surfaceCard).elevation(.thumb)
                    }
                    .overlay(alignment: .bottomLeading) {
                        CategorySticker(category: place.categoryGroup)
                            .padding(Spacing.md)
                    }
                    .overlay(alignment: .topLeading) {
                        OpenChip(place: place).padding(Spacing.md)
                    }
                PlaceCaption(
                    name: place.name,
                    meta: PlaceMeta(place, origin: location.coordinate, locale: locale, known: known)
                )
                .accessibilitySortPriority(1)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        // To say, the name is enough; VoiceOver reads the rest after it.
        .accessibilityInputLabels([Text(place.name)])
    }
}
