//
//  PlaceFacts.swift
//  Stashh
//
//  The small facts a place is described with: rating, open or closed, the caption under a photo.
//

import SwiftUI

// MARK: - RatingLabel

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

// MARK: - MetaDot

struct MetaDot: View {
    var body: some View {
        Circle()
            .fill(AppColor.textTertiary)
            .frame(width: 3, height: 3)
            .accessibilityHidden(true)
    }
}

// MARK: - OpenChip

/// Open or closed right now, on a photo's corner. Follows the clock by itself, so a grid does not
/// redraw every minute for it.
struct OpenChip: View {
    let place: Place

    var body: some View {
        TimelineView(.everyMinute) { context in
            if let isOpen = place.isOpen(at: context.date) {
                Text(isOpen ? .placeOpen : .placeClosed)
                    .textStyle(.nano)
                    .foregroundStyle(isOpen ? AppColor.textOpen : AppColor.textSecondary)
                    .padding(.horizontal, Spacing.md)
                    .padding(.vertical, Spacing.xs)
                    .background((isOpen ? AppGradient.openSign : AppGradient.closedSign), in: .capsule)
            }
        }
    }
}

// MARK: - PlaceCaption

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
                facts(showsReviews: true)
                facts(showsReviews: false)
            }
            .padding(.top, Spacing.hairline)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func facts(showsReviews: Bool) -> some View {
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
