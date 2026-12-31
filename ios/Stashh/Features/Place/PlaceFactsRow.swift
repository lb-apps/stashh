//
//  PlaceFactsRow.swift
//  Stashh
//

import SwiftUI

/// Rating · price · distance.
struct PlaceFactsRow: View {
    let meta: PlaceMeta
    let priceLevel: Int?

    var body: some View {
        if meta.rating != nil || meta.price != nil || meta.distance != nil {
            HStack(spacing: Spacing.sm) {
                RatingLabel(meta: meta)
                if let price = meta.price {
                    if meta.rating != nil { MetaDot() }
                    Text(price)
                        .accessibilityLabel(Text(.placePriceLabel(priceLevel ?? 0)))
                }
                if let distance = meta.distance {
                    if meta.rating != nil || meta.price != nil { MetaDot() }
                    Text(distance)
                }
            }
            .textStyle(.numeralCaption)
            .foregroundStyle(AppColor.textSecondary)
        }
    }
}
