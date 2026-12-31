//
//  ListCoverButton.swift
//  Stashh
//

import SwiftUI

/// A list's pile with its name under it, to switch on and off.
struct ListCoverButton: View {
    let list: PlaceList
    /// Newest first.
    let places: [Place]
    let isSelected: Bool
    let action: () -> Void

    private static let width: CGFloat = 104

    var body: some View {
        Button(action: action) {
            VStack(spacing: Spacing.sm) {
                ListCover(list: list, places: places)
                    .overlay(alignment: .topTrailing) {
                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3)
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(AppColor.textOnAccent, AppColor.accent)
                                .transition(.symbolEffect(.drawOn))
                        }
                    }
                Text(list.title)
                    .textStyle(.caption.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? AppColor.accent : AppColor.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(width: Self.width)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
