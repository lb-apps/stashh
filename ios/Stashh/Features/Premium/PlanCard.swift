//
//  PlanCard.swift
//  Stashh
//

import SwiftUI

struct PlanCard: View {
    let period: PremiumPeriod
    let offers: PremiumOffers?
    let isChosen: Bool
    let choose: () -> Void

    private var saving: Double? { period == .yearly ? offers?.yearlySaving : nil }

    var body: some View {
        Button(action: choose) {
            VStack(spacing: Spacing.sm) {
                Text(period == .yearly ? .premiumYearly : .premiumMonthly)
                    .textStyle(.label)
                VStack(spacing: Spacing.hairline) {
                    // While the prices load the card keeps its size.
                    Text(offers?[period].displayPrice ?? "₺000,00").textStyle(.headline)
                    Text(detail).textStyle(.caption).foregroundStyle(AppColor.textSecondary)
                }
                .monospacedDigit()
                .redacted(reason: offers == nil ? .placeholder : [])
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(AppColor.textPrimary)
            .padding(.horizontal, Spacing.lg)
            .padding(.top, Spacing.section)
            .padding(.bottom, Spacing.xl)
            .frame(maxWidth: .infinity)
            .background { PlanCardBackground(isChosen: isChosen) }
            .overlay(alignment: .topTrailing) {
                Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isChosen ? AppColor.accent : AppColor.fillStrong)
                    .contentTransition(.symbolEffect(.replace))
                    .padding(Spacing.md)
            }
            .overlay(alignment: .top) {
                if let saving {
                    Text(.premiumSave(saving.formatted(.percent.precision(.fractionLength(0)))))
                        .textStyle(.caption.weight(.bold))
                        .foregroundStyle(AppColor.textOnAccent)
                        .padding(.horizontal, Spacing.md)
                        .padding(.vertical, Spacing.hairline)
                        .background(AppGradient.cobalt, in: .capsule)
                        // Sits across the edge, half out of the card.
                        .visualEffect { badge, geometry in badge.offset(y: -geometry.size.height / 2) }
                }
            }
        }
        .buttonStyle(.pressable)
        .animation(Motion.pop, value: isChosen)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
        .accessibilityInputLabels([Text(period == .yearly ? .premiumYearly : .premiumMonthly)])
    }

    private var detail: LocalizedStringResource {
        guard let offers, period == .yearly else { return .premiumBilledMonthly }
        return .premiumPerMonth(offers.yearly.displayPricePerMonth)
    }
}
