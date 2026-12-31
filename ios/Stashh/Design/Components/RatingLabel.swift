//
//  RatingLabel.swift
//  Stashh
//

import SwiftUI

struct RatingLabel: View {
    let meta: PlaceMeta
    var showsReviews = true

    var body: some View {
        if let rating = meta.rating {
            HStack(spacing: Spacing.xxs) {
                Image(systemName: "star.fill")
                    .imageScale(.small)
                    .foregroundStyle(AppColor.star)
                Text(rating).foregroundStyle(AppColor.textPrimary)
                if showsReviews, let reviews = meta.reviews {
                    Text(verbatim: "(\(reviews))").foregroundStyle(AppColor.textSecondary)
                }
            }
            .textStyle(.numeralCaption)
            .monospacedDigit()
            .lineLimit(1)
            .accessibilityElement()
            .accessibilityLabel(meta.ratingLabel ?? rating)
        }
    }
}
