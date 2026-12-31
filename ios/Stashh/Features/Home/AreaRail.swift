//
//  AreaRail.swift
//  Stashh
//

import SwiftUI

/// Neighbourhoods as small maps, the one with the most saves first.
struct AreaRail: View {
    private static let tileWidth: CGFloat = 168

    let areas: [Area]
    let onPick: (Area) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: Spacing.rowGap) {
                ForEach(areas) { area in
                    AreaTile(area: area) { onPick(area) }.frame(width: Self.tileWidth)
                }
            }
            .scrollTargetLayout()
            .padding(.vertical, Spacing.lg)
        }
        .scrollTargetBehavior(.viewAligned)
        .contentMargins(.horizontal, Spacing.gutter, for: .scrollContent)
        .scrollIndicators(.hidden)
        .padding(.vertical, -Spacing.lg)
    }
}
