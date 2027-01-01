//
//  FilterChipLabel.swift
//  Stashh
//

import SwiftUI

struct FilterChipLabel: View {
    let title: Text
    let symbol: FilterSymbol
    /// Set, the chip is cobalt, and the symbol white: its own colours would be lost there.
    let isOn: Bool
    var hasMenu = true

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: symbol.name)
                .font(.subheadline.weight(.semibold))
                .symbolRenderingMode(isOn ? .monochrome : .multicolor)
                .foregroundStyle(isOn ? AppColor.textOnAccent : symbol.tint)
                .accessibilityHidden(true)
            title.textStyle(.caption.weight(.semibold)).lineLimit(1)
            if hasMenu {
                Image(systemName: "chevron.down").font(.caption.bold()).imageScale(.small).accessibilityHidden(true)
            }
        }
        .frame(minHeight: Spacing.section)
    }
}
