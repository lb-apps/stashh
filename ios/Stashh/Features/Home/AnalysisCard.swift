//
//  AnalysisCard.swift
//  Stashh
//

import SwiftUI

struct AnalysisCard<Mark: View, Content: View>: View {
    @ViewBuilder let mark: Mark
    @ViewBuilder let content: Content
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 44

    var body: some View {
        HStack(spacing: Spacing.xl) {
            mark
                .font(.headline)
                .foregroundStyle(AppColor.textOnAccent)
                .frame(width: size, height: size)
                .background(AppColor.accent.glossy(), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.md) { content }
        }
        .padding(Spacing.xl)
        .background { RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(AppColor.surfaceCard).elevation(.card) }
    }
}
