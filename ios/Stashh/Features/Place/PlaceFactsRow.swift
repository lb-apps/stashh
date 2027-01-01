//
//  PlaceFactsRow.swift
//  Stashh
//

import SwiftUI

/// Rating · price · distance, or one under another where large text leaves no room for a row.
struct PlaceFactsRow: View {
    let meta: PlaceMeta
    let priceLevel: Int?

    var body: some View {
        if meta.rating != nil || meta.price != nil || meta.distance != nil {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.sm) { facts(areDotted: true) }
                VStack(alignment: .leading, spacing: Spacing.xxs) { facts(areDotted: false) }
            }
            .lineLimit(1)
            .textStyle(.numeralCaption)
            .foregroundStyle(AppColor.textSecondary)
        }
    }

    @ViewBuilder
    private func facts(areDotted: Bool) -> some View {
        RatingLabel(meta: meta)
        if let price = meta.price {
            if areDotted, meta.rating != nil { MetaDot() }
            Text(price).accessibilityLabel(Text(.placePriceLabel(priceLevel ?? 0)))
        }
        if let distance = meta.distance {
            if areDotted, meta.rating != nil || meta.price != nil { MetaDot() }
            Text(distance)
        }
    }
}
