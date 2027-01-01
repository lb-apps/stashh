//
//  NearbyRail.swift
//  Stashh
//

import SwiftUI

/// The nearest places as cards along the bottom of the map, one in the middle: the map goes to it.
struct NearbyRail: View {
    let places: [Place]
    /// The place whose card is in the middle.
    @Binding var front: String?
    let open: (Place) -> Void

    /// What shows of the cards on either side.
    private static let peek: CGFloat = 20
    /// On an iPhone on its side a card does not need the whole width.
    private static let widest: CGFloat = 340

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var width: CGFloat = 0

    private var cardWidth: CGFloat { min(Self.widest, max(0, width - 2 * (Self.peek + Spacing.lg))) }

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: Spacing.lg) {
                ForEach(places) { place in
                    PlaceCard(place: place, width: cardWidth, photoHeight: cardWidth * 9 / 16) { open(place) }
                        .scrollTransition(.interactive, axis: .horizontal) { [reduceMotion] content, phase in
                            content.scaleEffect(phase.isIdentity || reduceMotion ? 1 : 0.94)
                        }
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $front)
        // The first and the last card reach the middle too.
        .contentMargins(.horizontal, max(0, (width - cardWidth) / 2), for: .scrollContent)
        .scrollIndicators(.hidden)
        // The cards' shadows reach past the rail.
        .scrollClipDisabled()
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .fixedSize(horizontal: false, vertical: true)
        .sensoryFeedback(.selection, trigger: front) { old, new in old != nil && new != nil }
    }
}
