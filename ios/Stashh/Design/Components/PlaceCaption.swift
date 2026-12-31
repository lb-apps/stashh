//
//  PlaceCaption.swift
//  Stashh
//

import SwiftUI

/// Under a place's photo: name, neighbourhood · category, rating · distance.
struct PlaceCaption: View {
    let name: String
    let meta: PlaceMeta

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.hairline) {
            Text(name)
                .textStyle(.callout)
                .foregroundStyle(AppColor.textPrimary)
            Text(meta.subtitle)
                .runsWithTheScreen()
                .textStyle(.caption)
                .foregroundStyle(AppColor.textSecondary)
            // Half a number says nothing: the reviews go first where the line is too short.
            ViewThatFits(in: .horizontal) {
                PlaceCaptionFacts(meta: meta, showsReviews: true)
                PlaceCaptionFacts(meta: meta, showsReviews: false)
            }
            .padding(.top, Spacing.hairline)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
