//
//  BlankCard.swift
//  Stashh
//

import SwiftUI

/// A card with nothing on it, for behind another one.
struct BlankCard: View {
    let color: Color
    let size: CGFloat
    let radius: CGFloat
    let edge: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: radius)
            .fill(color)
            .strokeBorder(AppColor.white, lineWidth: edge)
            .frame(width: size, height: size)
    }
}
