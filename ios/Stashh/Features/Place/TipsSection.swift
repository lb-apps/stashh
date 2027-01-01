//
//  TipsSection.swift
//  Stashh
//

import SwiftUI

/// What the video said to order, do or know.
struct TipsSection: View {
    let tips: [VenueRecommendation]

    var body: some View {
        if !tips.isEmpty {
            GroupBox {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    ForEach(tips, id: \.self) { tip in
                        HStack(alignment: .top, spacing: Spacing.lg) {
                            Image(systemName: tip.kind.symbol)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(AppColor.accent)
                                .frame(width: Spacing.section)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: Spacing.hairline) {
                                Text(tip.kind.label).textStyle(.micro).foregroundStyle(AppColor.cobalt700)
                                Text(tip.summary).textStyle(.body).foregroundStyle(AppColor.textPrimary)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Spacing.sm)
            } label: {
                Text(.placeFromTheVideo)
                    .textStyle(.headline)
                    .foregroundStyle(AppColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            .backgroundStyle(AppColor.cobalt50)
            .padding(.horizontal, Spacing.gutter)
        }
    }
}
