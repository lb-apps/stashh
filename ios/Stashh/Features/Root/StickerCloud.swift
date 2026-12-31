//
//  StickerCloud.swift
//  Stashh
//

import SwiftUI

/// The kinds of places a map fills with, dropped in one after another and drifting in place.
struct StickerCloud: View {
    private struct Sticker: Identifiable {
        let category: PlaceCategory
        /// From the middle, as a share of the cloud's size.
        let x: CGFloat
        let y: CGFloat
        let width: CGFloat
        let tilt: Double
        var id: PlaceCategory { category }
    }

    private static let stickers = [
        Sticker(category: .food, x: -0.02, y: 0.02, width: 116, tilt: -5),
        Sticker(category: .coffee, x: -0.32, y: -0.2, width: 82, tilt: -14),
        Sticker(category: .bar, x: 0.31, y: -0.22, width: 88, tilt: 12),
        Sticker(category: .park, x: -0.33, y: 0.26, width: 70, tilt: 10),
        Sticker(category: .sweets, x: 0.33, y: 0.24, width: 76, tilt: -9),
    ]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isIn = false

    var body: some View {
        GeometryReader { proxy in
            ForEach(Array(Self.stickers.enumerated()), id: \.element.id) { index, sticker in
                CategorySticker(category: sticker.category, width: sticker.width)
                    .rotationEffect(.degrees(sticker.tilt))
                    .phaseAnimator([false, true]) { view, isUp in
                        view.offset(y: reduceMotion ? 0 : isUp ? -5 : 5)
                    } animation: { _ in
                        .easeInOut(duration: 2.4 + Double(index) * 0.3)
                    }
                    .scaleEffect(isIn || reduceMotion ? 1 : 0.4)
                    .opacity(isIn ? 1 : 0)
                    .position(
                        x: proxy.size.width * (0.5 + sticker.x),
                        y: proxy.size.height * (0.5 + sticker.y)
                    )
                    .animation(
                        Motion.respecting(reduceMotion: reduceMotion, Motion.pop).delay(reduceMotion ? 0 : Double(index) * 0.07),
                        value: isIn
                    )
            }
        }
        .accessibilityHidden(true)
        .onAppear { isIn = true }
    }
}
