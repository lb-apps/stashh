//
//  CategorySticker.swift
//  Stashh
//

import SwiftUI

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
