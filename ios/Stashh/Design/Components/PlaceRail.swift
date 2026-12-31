//
//  PlaceRail.swift
//  Stashh
//

import SwiftUI

/// Cards that snap to the edge and ease back as they leave it.
struct PlaceRail: View {
    let places: [Place]
    let entry: AnalyticsEvent.PlaceEntry

    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: Spacing.rowGap) {
                ForEach(places) { place in
                    PlaceCard(place: place) { router.open(place, entry: entry) }
                        .scrollTransition(.interactive, axis: .horizontal) { [reduceMotion] content, phase in
                            content.scaleEffect(phase.isIdentity || reduceMotion ? 1 : 0.94)
                        }
                        .transition(reduceMotion ? .opacity : .scale(scale: Motion.enterScale).combined(with: .opacity))
                }
            }
            .scrollTargetLayout()
            // Room for the cards' shadows, which the rail would clip.
            .padding(.vertical, Spacing.xl)
        }
        .scrollTargetBehavior(.viewAligned)
        .contentMargins(.horizontal, Spacing.gutter, for: .scrollContent)
        .scrollIndicators(.hidden)
        .padding(.vertical, -Spacing.xl)
    }
}
