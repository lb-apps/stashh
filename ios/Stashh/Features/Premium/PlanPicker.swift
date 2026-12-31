//
//  PlanPicker.swift
//  Stashh
//

import SwiftUI

/// Yearly and monthly as two cards. A native picker has no room for a price and what it saves.
struct PlanPicker: View {
    let model: PaywallModel
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Spacing.section))
            : AnyLayout(HStackLayout(spacing: Spacing.lg))
        layout {
            ForEach(PremiumPeriod.allCases) { period in
                PlanCard(period: period, offers: model.offers, isChosen: model.period == period) { model.choose(period) }
            }
        }
        // Room for the saving on the yearly card's top edge.
        .padding(.top, Spacing.lg)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(.premiumPeriod))
    }
}
