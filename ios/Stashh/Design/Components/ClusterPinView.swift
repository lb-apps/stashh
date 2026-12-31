//
//  ClusterPinView.swift
//  Stashh
//

import SwiftUI

/// Several places too close to tell apart at this zoom.
struct ClusterPinView: View {
    let count: Int

    private static let disc: CGFloat = 40
    private static let ring: CGFloat = 3
    static let diameter = disc + 2 * ring

    var body: some View {
        Text(count, format: .number)
            .textStyle(.numeralCaption.weight(.black))
            .foregroundStyle(AppColor.textOnAccent)
            .contentTransition(.numericText())
            .frame(minWidth: Self.disc, minHeight: Self.disc)
            .background(AppGradient.cobalt, in: .circle)
            .padding(Self.ring)
            .background { Circle().fill(AppColor.white).elevation(.pin) }
    }
}
