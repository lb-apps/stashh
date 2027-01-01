//
//  FannedCards.swift
//  Stashh
//

import SwiftUI

/// Two cards turned out behind the front one.
struct FannedCards<Front: View, Left: View, Right: View>: View {
    let back: CGFloat
    let fan: CGFloat
    let radius: CGFloat
    @ViewBuilder let front: Front
    @ViewBuilder let left: Left
    @ViewBuilder let right: Right

    private static var tilt: Angle { .degrees(9) }
    private static var edge: CGFloat { 2 }

    var body: some View {
        ZStack {
            card(left).rotationEffect(-Self.tilt).offset(x: -fan)
            card(right).rotationEffect(Self.tilt).offset(x: fan)
            front
                .padding(Self.edge)
                .background {
                    RoundedRectangle(cornerRadius: radius + Self.edge).fill(AppColor.white).elevation(.thumb)
                }
        }
        .accessibilityHidden(true)
    }

    private func card(_ content: some View) -> some View {
        content
            .frame(width: back, height: back)
            .clipShape(.rounded(radius))
            .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(AppColor.white, lineWidth: Self.edge) }
    }
}
