//
//  CategoryArt.swift
//  Stashh
//

import SwiftUI

// MARK: - CategoryGlyph

/// A category's white symbol. Decorative: the category is always named beside it.
struct CategoryGlyph: View {
    let category: PlaceCategory
    let size: CGFloat

    var body: some View {
        Image(systemName: category.symbol)
            .resizable()
            .fontWeight(.semibold)
            .scaledToFit()
            .frame(width: size, height: size)
            .foregroundStyle(AppColor.white)
            .accessibilityHidden(true)
    }
}

// MARK: - CategorySticker

/// A category as a sticker on a photo: a glossy tile in its colour with a white die-cut edge, stuck
/// on a few degrees crooked.
struct CategorySticker: View {
    let category: PlaceCategory
    var width: CGFloat = 34

    private static let edge: CGFloat = 3
    private static let tilt = Angle.degrees(-4)

    var body: some View {
        let height = width * 0.86
        CategoryGlyph(category: category, size: width * 0.47)
            .frame(width: width, height: height)
            .background(AppColor.pin(category).glossy(), in: .rounded(height * 0.34))
            .padding(Self.edge)
            .background {
                RoundedRectangle(cornerRadius: height * 0.34 + Self.edge)
                    .fill(AppColor.white)
                    .elevation(.pin)
            }
            .rotationEffect(Self.tilt)
            .accessibilityHidden(true)
    }
}

// MARK: - CategoryOrb

/// A category as a round disc: list covers, pills, the scoreboard's tiles.
struct CategoryOrb: View {
    let category: PlaceCategory
    var size: CGFloat = 44

    var body: some View {
        CategoryGlyph(category: category, size: size * 0.46)
            .frame(width: size, height: size)
            .background(AppColor.pin(category).glossy(), in: .circle)
            .accessibilityHidden(true)
    }
}
