//
//  RegularSticker.swift
//  Stashh
//

import SwiftUI

/// "Kadıköy regular", slapped on.
struct RegularSticker: View {
    let district: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isOn = false

    var body: some View {
        Text(.profileRegular(district))
            .textStyle(.caption.weight(.heavy))
            // Large text takes a second line instead of an ellipsis.
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(AppColor.textPrimary)
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.xs)
            .background { Capsule().fill(AppColor.acid).elevation(.float) }
            .rotationEffect(.degrees(4))
            .scaleEffect(isOn || reduceMotion ? 1 : 1.6)
            .opacity(isOn ? 1 : 0)
            .onAppear {
                withAnimation(Motion.pop.delay(0.35)) { isOn = true }
            }
            .sensoryFeedback(.impact(weight: .light), trigger: isOn)
    }
}
