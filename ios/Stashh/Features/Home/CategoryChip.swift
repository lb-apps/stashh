//
//  CategoryChip.swift
//  Stashh
//

import SwiftUI

/// A category's orb and name in a glass capsule. The orb sits the same distance from the left as
/// from the top and the bottom, which the system's glass button style does not allow.
struct CategoryChip: View {
    let category: PlaceCategory
    let isSelected: Bool
    let action: () -> Void

    @ScaledMetric(relativeTo: .body) private var orbSize = 28.0
    @Environment(\.accessibilityDifferentiateWithoutColor) private var needsMark

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                CategoryOrb(category: category, size: orbSize)
                Text(category.label)
                    .textStyle(.label)
                    .foregroundStyle(isSelected ? AppColor.textOnAccent : AppColor.textPrimary)
                if isSelected, needsMark {
                    Image(systemName: "checkmark").font(.footnote.bold()).foregroundStyle(AppColor.textOnAccent).accessibilityHidden(true)
                }
            }
            .padding(.vertical, Spacing.sm)
            .padding(.leading, Spacing.sm)
            .padding(.trailing, Spacing.xl)
            .contentShape(.capsule)
            .glassEffect(isSelected ? .regular.tint(AppColor.accent).interactive() : .regular.interactive(), in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
