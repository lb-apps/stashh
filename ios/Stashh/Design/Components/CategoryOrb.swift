//
//  CategoryOrb.swift
//  Stashh
//

import SwiftUI

/// A category as a round disc: list covers, chips, the library's tiles.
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
