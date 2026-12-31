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

private extension RecommendationKind {
    var symbol: String {
        switch self {
        case .dish: "fork.knife"
        case .drink: "cup.and.saucer.fill"
        case .cocktail: "wineglass.fill"
        case .dessert: "birthday.cake.fill"
        case .activity: "figure.walk"
        case .ordering: "list.bullet.clipboard.fill"
        case .timing: "clock.fill"
        case .general: "lightbulb.fill"
        }
    }

    var label: LocalizedStringResource {
        switch self {
        case .dish: .placeTipDish
        case .drink: .placeTipDrink
        case .cocktail: .placeTipCocktail
        case .dessert: .placeTipDessert
        case .activity: .placeTipActivity
        case .ordering: .placeTipOrdering
        case .timing: .placeTipTiming
        case .general: .placeTipGeneral
        }
    }
}
