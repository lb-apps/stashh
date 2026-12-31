//
//  FilterChipLabel.swift
//  Stashh
//

import SwiftUI

struct FilterChipLabel: View {
    let title: Text
    var hasMenu = true

    var body: some View {
        HStack(spacing: Spacing.xs) {
            title.textStyle(.caption.weight(.semibold)).lineLimit(1)
            if hasMenu {
                Image(systemName: "chevron.down").font(.caption.bold()).imageScale(.small).accessibilityHidden(true)
            }
        }
        .frame(minHeight: Spacing.section)
    }
}
