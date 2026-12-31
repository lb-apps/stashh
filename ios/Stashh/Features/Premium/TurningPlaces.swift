//
//  TurningPlaces.swift
//  Stashh
//

import SwiftUI

/// The wheel itself: level cards around its middle, turning for as long as it is on screen.
struct TurningPlaces: View {
    let photos: [Place]
    let card: CGFloat
    let radius: CGFloat

    private static let slots = 27
    private static let turnDuration = 120.0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turn = 0.0

    var body: some View {
        ZStack {
            ForEach(0 ..< Self.slots, id: \.self) { slot in
                let place = photos[slot % min(photos.count, Self.slots)]
                let angle = Double(slot) / Double(Self.slots) * 360
                PlacePhoto(url: place.thumbnailUrl, category: place.categoryGroup, drawnSize: card, glyphSize: 28)
                    .frame(width: card, height: card)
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
                    .offset(x: radius)
                    .rotationEffect(.degrees(angle))
            }
        }
        .rotationEffect(.degrees(turn))
        .accessibilityHidden(true)
        .onAppear(perform: startTurning)
    }

    private func startTurning() {
        guard !reduceMotion else { return }
        withAnimation(.linear(duration: Self.turnDuration).repeatForever(autoreverses: false)) { turn = 360 }
    }
}
