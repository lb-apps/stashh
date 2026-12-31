//
//  PlaceCard.swift
//  Stashh
//

import SwiftUI

/// On a rail: one and a half to a screen, a 4:3 photo with the sticker straddling its bottom edge.
struct PlaceCard: View {
    let place: Place
    var photoHeight: CGFloat = 160
    let action: () -> Void

    static let width: CGFloat = 214

    @Environment(\.locale) private var locale
    @Environment(LocationStore.self) private var location

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                PlacePhoto(url: place.thumbnailUrl, category: place.categoryGroup, drawnSize: Self.width)
                    .frame(width: Self.width, height: photoHeight)
                    .overlay(alignment: .topLeading) {
                        OpenChip(place: place).padding(Spacing.md)
                    }
                PlaceCaption(
                    name: place.name,
                    meta: PlaceMeta(place, origin: location.coordinate, locale: locale)
                )
                .padding(.horizontal, Spacing.xl)
                .padding(.top, Spacing.xxl)
                .padding(.bottom, Spacing.xl)
            }
            .overlay(alignment: .topLeading) {
                CategorySticker(category: place.categoryGroup, width: 36)
                    .offset(forward: Spacing.lg, y: photoHeight - 19)
            }
            .frame(width: Self.width)
            .background(AppColor.surfaceCard)
            .clipShape(.rounded(Radius.card))
            .background {
                RoundedRectangle(cornerRadius: Radius.card).fill(AppColor.surfaceCard).elevation(.card)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
