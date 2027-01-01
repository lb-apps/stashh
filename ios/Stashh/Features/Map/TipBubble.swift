//
//  TipBubble.swift
//  Stashh
//

import SwiftUI

/// A tip from the video, over the place it is about.
struct TipBubble: View {
    let text: String
    /// What kind of tip it is.
    let symbol: String
    let category: PlaceCategory
    var tailX: CGFloat = 0
    var open: () -> Void = {}

    static let maxWidth: CGFloat = 220

    var body: some View {
        Button(action: open) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                Image(systemName: symbol).foregroundStyle(AppColor.pin(category))
                Text(text)
                    .foregroundStyle(AppColor.textPrimary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
            }
            .textStyle(.caption.weight(.semibold))
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.sm)
            .padding(.bottom, TipBubbleShape.tail.height)
            .background { TipBubbleShape(tailX: tailX).fill(AppColor.white).elevation(.float) }
        }
        .buttonStyle(.pressable)
        // Larger text would hide the map under it.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}
