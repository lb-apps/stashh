//
//  CategoryArt.swift
//  Stashh
//

import SwiftUI

/// What stands in for a place's photo: its category's gradient and symbol.
struct CategoryArt: View {
    let category: PlaceCategory
    let glyphSize: CGFloat

    var body: some View {
        Rectangle()
            .fill(AppGradient.category(category))
            .background(AppColor.surfaceCard)
            .overlay {
                CategoryGlyph(category: category, size: glyphSize).opacity(0.5)
            }
    }
}
