//
//  PlacesWheel.swift
//  Stashh
//

import SwiftUI

/// The places a person saved last, as level cards riding the top of a big wheel that turns slowly,
/// with the headline inside the arc. Under a few photos it would repeat the same ones, so the
/// headline stands alone. Still for people who ask for reduced motion.
struct PlacesWheel<Headline: View>: View {
    /// Places with a photo, newest first.
    let photos: [Place]
    @ViewBuilder let headline: Headline

    private static var minimum: Int { 4 }
    private static var card: CGFloat { 88 }
    private static var radius: CGFloat { 340 }
    /// How far under the arc's bottom edge the wheel's centre sits: only its top shows.
    private static var drop: CGFloat { 185 }
    /// A headline no wider than this clears every card at every angle.
    private static var inner: CGFloat { 320 }
    /// Room above the top card for its edge and shadow.
    private static var headroom: CGFloat { 6 }

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if photos.count < Self.minimum || typeSize.isAccessibilitySize {
            headline.frame(maxWidth: .infinity).padding(.horizontal, Spacing.gutter).padding(.top, Spacing.section)
        } else {
            Color.clear
                .frame(height: Self.radius + Self.card / 2 + Self.headroom - Self.drop)
                .overlay(alignment: .bottom) {
                    TurningPlaces(photos: photos, card: Self.card, radius: Self.radius).frame(width: 0, height: 0).offset(y: Self.drop)
                }
                .clipped()
                .overlay(alignment: .bottom) { headline.frame(maxWidth: Self.inner) }
        }
    }
}
