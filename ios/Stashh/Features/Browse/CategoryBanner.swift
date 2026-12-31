//
//  CategoryBanner.swift
//  Stashh
//

import SwiftUI

/// The category as a poster: its colour, its symbol large and cropped behind, its sticker and its name.
struct CategoryBanner: View {
    let category: PlaceCategory
    let stretch: CGFloat

    @Environment(\.dynamicTypeSize) private var typeSize

    static let height: CGFloat = 268
    private static let backdropSize: CGFloat = 260
    private static let stickerWidth: CGFloat = 104

    var body: some View {
        AppGradient.banner(category)
            .frame(height: Self.height + stretch)
            .overlay(alignment: .topTrailing) {
                CategoryGlyph(category: category, size: Self.backdropSize)
                    .opacity(0.14)
                    .rotationEffect(.degrees(-14))
                    .offset(forward: Self.backdropSize * 0.24, y: -Spacing.lg)
            }
            .overlay(alignment: .bottomTrailing) {
                if !typeSize.isAccessibilitySize {
                    CategorySticker(category: category, width: Self.stickerWidth)
                        .padding(Spacing.section)
                }
            }
            .overlay(alignment: .bottomLeading) {
                Text(category.label)
                    .textStyle(.display1)
                    .foregroundStyle(AppColor.textOnAccent)
                    .minimumScaleFactor(0.5)
                    .lineLimit(2)
                    .padding(.horizontal, Spacing.gutter)
                    .padding(.bottom, Spacing.section)
                    .padding(.trailing, typeSize.isAccessibilitySize ? 0 : Self.stickerWidth + Spacing.section)
            }
            .clipped()
    }
}
