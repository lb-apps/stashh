//
//  TipsSection.swift
//  Stashh
//

import SwiftUI

/// What the video said to order, do or know.
struct TipsSection: View {
    let tips: [VenueRecommendation]

    @Environment(TipTranslations.self) private var translations
    @State private var showsOriginal = false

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
                                Text(text(for: tip))
                                    .textStyle(.body)
                                    .foregroundStyle(AppColor.textPrimary)
                                    .contentTransition(.opacity)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    TipsTranslationButton(
                        isTranslated: tips.contains { translations.text(for: $0) != nil },
                        showsOriginal: $showsOriginal.animation(Motion.fade)
                    )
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

    private func text(for tip: VenueRecommendation) -> String {
        showsOriginal ? tip.summary : translations.text(for: tip) ?? tip.summary
    }
}
