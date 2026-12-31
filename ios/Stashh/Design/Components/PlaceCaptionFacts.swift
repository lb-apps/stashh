//
//  PlaceCaptionFacts.swift
//  Stashh
//

import SwiftUI

/// The caption's last line: rating · distance.
struct PlaceCaptionFacts: View {
    let meta: PlaceMeta
    let showsReviews: Bool

    var body: some View {
        HStack(spacing: Spacing.xs) {
            RatingLabel(meta: meta, showsReviews: showsReviews)
            if let distance = meta.distance {
                if meta.rating != nil { MetaDot() }
                Text(distance)
                    .textStyle(.numeralCaption.weight(.medium))
                    .foregroundStyle(AppColor.textSecondary)
            }
        }
    }
}
