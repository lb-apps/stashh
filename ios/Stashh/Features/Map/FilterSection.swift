//
//  FilterSection.swift
//  Stashh
//

import SwiftUI

struct FilterSection<Content: View>: View {
    let title: LocalizedStringResource
    var value: String?
    var isEdgeToEdge = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).textStyle(.headline).foregroundStyle(AppColor.textPrimary).accessibilityAddTraits(.isHeader)
                Spacer(minLength: Spacing.sm)
                if let value {
                    Text(value)
                        .textStyle(.label)
                        .foregroundStyle(AppColor.accent)
                        .contentTransition(.numericText())
                        // The slider says it.
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, Spacing.gutter)
            content.padding(.horizontal, isEdgeToEdge ? 0 : Spacing.gutter)
        }
    }
}
