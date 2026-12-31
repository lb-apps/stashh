//
//  FannedCards.swift
//  Stashh
//

import SwiftUI

/// Two blank cards turned out behind the front one.
struct FannedCards<Front: View>: View {
    let back: CGFloat
    let fan: CGFloat
    let radius: CGFloat
    @ViewBuilder let front: Front

    private static var tilt: Angle { .degrees(9) }
    private static var edge: CGFloat { 2 }

    var body: some View {
        ZStack {
            BlankCard(color: AppColor.fill, size: back, radius: radius, edge: Self.edge).rotationEffect(-Self.tilt).offset(x: -fan)
            BlankCard(color: AppColor.fillStrong, size: back, radius: radius, edge: Self.edge).rotationEffect(Self.tilt).offset(x: fan)
            front
                .padding(Self.edge)
                .background {
                    RoundedRectangle(cornerRadius: radius + Self.edge).fill(AppColor.white).elevation(.thumb)
                }
        }
        .accessibilityHidden(true)
    }
}
