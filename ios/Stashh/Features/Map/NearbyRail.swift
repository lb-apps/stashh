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

    /// Lower than on home: the map keeps most of the screen.
    private static let photoHeight: CGFloat = 104

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var width: CGFloat = 0

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: Spacing.lg) {
                ForEach(places) { place in
                    PlaceCard(place: place, photoHeight: Self.photoHeight) { open(place) }
                        .scrollTransition(.interactive, axis: .horizontal) { [reduceMotion] content, phase in
                            content.scaleEffect(phase.isIdentity || reduceMotion ? 1 : 0.94)
                        }
                }
            }
            .scrollTargetLayout()
            // Room for the cards' shadows, which the rail would clip.
            .padding(.vertical, Spacing.xl)
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $front)
        // The first and the last card reach the middle too.
        .contentMargins(.horizontal, max(Spacing.gutter, (width - PlaceCard.width(at: typeSize)) / 2), for: .scrollContent)
        .scrollIndicators(.hidden)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, -Spacing.xl)
        .sensoryFeedback(.selection, trigger: front) { old, new in old != nil && new != nil }
    }
}
