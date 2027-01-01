//
//  PlaceCard.swift
//  Stashh
//

import SwiftUI

/// On a rail: a photo with the sticker straddling its bottom edge, one and a half to a screen unless told
/// how wide.
struct PlaceCard: View {
    let place: Place
    var width: CGFloat?
    var photoHeight: CGFloat = 160
    let action: () -> Void

    /// Wider for accessibility text, which would leave a few letters to a line.
    private var usualWidth: CGFloat { typeSize.isAccessibilitySize ? 300 : 214 }

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    @Environment(LocationStore.self) private var location

    var body: some View {
        let width = width ?? usualWidth
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                PlacePhoto(url: place.thumbnailUrl, category: place.categoryGroup, drawnSize: width)
                    .frame(width: width, height: photoHeight)
                    .overlay(alignment: .topLeading) {
                        OpenChip(place: place).padding(Spacing.md)
                    }
                PlaceCaption(
                    name: place.name,
                    meta: PlaceMeta(place, origin: location.coordinate, locale: locale)
                )
                .accessibilitySortPriority(1)
                .padding(.horizontal, Spacing.xl)
                .padding(.top, Spacing.xxl)
                .padding(.bottom, Spacing.xl)
            }
            .overlay(alignment: .topLeading) {
                CategorySticker(category: place.categoryGroup, width: 36)
                    .offset(x: Spacing.lg, y: photoHeight - 19)
            }
            .frame(width: width)
            .background(AppColor.surfaceCard)
            .clipShape(.rounded(Radius.card))
            .background {
                RoundedRectangle(cornerRadius: Radius.card).fill(AppColor.surfaceCard).elevation(.card)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        // To say, the name is enough; VoiceOver reads the rest after it.
        .accessibilityInputLabels([Text(place.name)])
    }
}
