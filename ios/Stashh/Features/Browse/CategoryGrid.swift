//
//  CategoryGrid.swift
//  Stashh
//

import SwiftUI

/// Categories as glass buttons, two to a row.
struct CategoryGrid: View {
    let categories: [CategoryCount]
    let onPick: (CategoryCount) -> Void

    var body: some View {
        GlassEffectContainer(spacing: 0) {
            LazyVGrid(columns: [GridItem(spacing: Spacing.rowGap), GridItem()], spacing: Spacing.rowGap) {
                ForEach(categories) { item in
                    Button { onPick(item) } label: {
                        HStack(spacing: Spacing.lg) {
                            CategoryOrb(category: item.category)
                            Text(item.category.label).textStyle(.label).foregroundStyle(AppColor.textPrimary).lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, Spacing.xs)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.roundedRectangle(radius: Radius.card))
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isButton)
                }
            }
        }
    }
}
