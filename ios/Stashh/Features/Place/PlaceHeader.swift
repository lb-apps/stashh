//
//  PlaceHeader.swift
//  Stashh
//

import SwiftUI

struct PlaceHeader: View {
    let place: Place

    @Environment(\.locale) private var locale
    @Environment(LocationStore.self) private var location
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let meta = PlaceMeta(place, origin: location.coordinate, locale: locale)
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xl))
            : AnyLayout(HStackLayout(spacing: Spacing.xl))
        VStack(alignment: .leading, spacing: Spacing.lg) {
            layout {
                PlacePhoto(url: place.thumbnailUrl, category: place.categoryGroup, drawnSize: 84, glyphSize: 32)
                    .frame(width: 84, height: 84)
                    .clipShape(.rounded(Radius.cta))
                    .overlay(alignment: .bottomTrailing) {
                        CategorySticker(category: place.categoryGroup, width: 32).offset(forward: 8, y: 8)
                    }
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    HStack(spacing: Spacing.xs) {
                        Text(place.categoryGroup.label).foregroundStyle(AppColor.textSecondary)
                        if place.visitedAt != nil {
                            Label(.placeVisited, systemImage: "checkmark")
                                .labelIconToTitleSpacing(Spacing.xxs)
                                .foregroundStyle(AppColor.textOpen)
                                .transition(.enter)
                        }
                    }
                    .textStyle(.micro)
                    Text(place.name)
                        .textStyle(.title1.weight(.heavy))
                        .foregroundStyle(AppColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                }
            }
            if let address = place.shortFormattedAddress ?? place.address {
                Text(address)
                    .textStyle(.body)
                    .foregroundStyle(AppColor.textSecondary)
                    .textSelection(.enabled)
            }
            PlaceFactsRow(meta: meta, priceLevel: place.priceLevel)
        }
        .padding(.horizontal, Spacing.gutter)
        .animation(Motion.pop, value: place.visitedAt != nil)
    }
}
