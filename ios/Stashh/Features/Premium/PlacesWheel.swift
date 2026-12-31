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

    private static var slots: Int { 27 }
    private static var minimum: Int { 4 }
    private static var card: CGFloat { 88 }
    private static var radius: CGFloat { 340 }
    /// How far under the arc's bottom edge the wheel's centre sits: only its top shows.
    private static var drop: CGFloat { 185 }
    /// A headline no wider than this clears every card at every angle.
    private static var inner: CGFloat { 320 }
    /// Room above the top card for its edge and shadow.
    private static var headroom: CGFloat { 6 }
    private static var turnDuration: Double { 120 }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var turn = 0.0

    var body: some View {
        if photos.count < Self.minimum || typeSize.isAccessibilitySize {
            headline.frame(maxWidth: .infinity).padding(.horizontal, Spacing.gutter).padding(.top, Spacing.section)
        } else {
            Color.clear
                .frame(height: Self.radius + Self.card / 2 + Self.headroom - Self.drop)
                .overlay(alignment: .bottom) {
                    wheel.frame(width: 0, height: 0).offset(y: Self.drop)
                }
                .clipped()
                .overlay(alignment: .bottom) { headline.frame(maxWidth: Self.inner) }
                .onAppear {
                    guard !reduceMotion else { return }
                    withAnimation(.linear(duration: Self.turnDuration).repeatForever(autoreverses: false)) { turn = 360 }
                }
        }
    }

    private var wheel: some View {
        ZStack {
            ForEach(0 ..< Self.slots, id: \.self) { slot in
                let place = photos[slot % min(photos.count, Self.slots)]
                let angle = Double(slot) / Double(Self.slots) * 360
                PlacePhoto(url: place.thumbnailUrl, category: place.categoryGroup, drawnSize: Self.card, glyphSize: 28)
                    .frame(width: Self.card, height: Self.card)
                    .clipShape(.rounded(Radius.card))
                    .background {
                        // The white edge that sets a card off from the one it overlaps.
                        RoundedRectangle(cornerRadius: Radius.card + 3)
                            .fill(AppColor.white)
                            .padding(-3)
                            .elevation(.thumb)
                    }
                    // Turned back by as much as the wheel turns, so a card stays level.
                    .rotationEffect(.degrees(-angle - turn))
                    .offset(x: Self.radius)
                    .rotationEffect(.degrees(angle))
            }
        }
        .rotationEffect(.degrees(turn))
        .accessibilityHidden(true)
    }
}
