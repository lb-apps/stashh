//
//  FilterChipLabel.swift
//  Stashh
//

import SwiftUI

struct FilterChipLabel: View {
    let title: Text
    let symbol: FilterSymbol
    var hasMenu = true

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: symbol.name)
                .font(.subheadline.weight(.semibold))
                .symbolRenderingMode(.multicolor)
                .foregroundStyle(symbol.tint)
                .accessibilityHidden(true)
            title.textStyle(.caption.weight(.semibold)).lineLimit(1)
            if hasMenu {
                Image(systemName: "chevron.down").font(.caption.bold()).imageScale(.small).accessibilityHidden(true)
            }
        }
        .frame(minHeight: Spacing.section)
    }
}
