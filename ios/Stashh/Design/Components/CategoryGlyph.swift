//
//  CategoryGlyph.swift
//  Stashh
//

import SwiftUI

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
