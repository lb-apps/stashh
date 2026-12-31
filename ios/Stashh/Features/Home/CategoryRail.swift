//
//  CategoryRail.swift
//  Stashh
//

import SwiftUI

/// Category chips in two rows that scroll together; the first row takes the odd one.
struct CategoryRail: View {
    let categories: [CategoryCount]
    /// The one switched on, where the rail picks instead of opening.
    var selected: PlaceCategory?
    let onPick: (CategoryCount) -> Void

    private var rows: [[CategoryCount]] {
        let half = (categories.count + 1) / 2
        return [Array(categories.prefix(half)), Array(categories.dropFirst(half))].filter { !$0.isEmpty }
    }

    var body: some View {
        ScrollView(.horizontal) {
            GlassEffectContainer(spacing: 0) {
                VStack(alignment: .leading, spacing: Spacing.md) {
                    ForEach(rows, id: \.first?.category) { row in
                        HStack(spacing: Spacing.md) {
                            ForEach(row) { item in
                                CategoryChip(category: item.category, isSelected: item.category == selected) { onPick(item) }
                            }
                        }
                    }
                }
            }
            .padding(.vertical, Spacing.lg)
        }
        .contentMargins(.horizontal, Spacing.gutter, for: .scrollContent)
        .scrollIndicators(.hidden)
        .padding(.vertical, -Spacing.lg)
    }
}
