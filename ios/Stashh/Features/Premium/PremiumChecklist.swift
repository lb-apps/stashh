//
//  PremiumChecklist.swift
//  Stashh
//

import SwiftUI

struct PremiumChecklist: View {
    let items: [LocalizedStringResource]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            ForEach(items, id: \.key) { item in
                Label { Text(item).textStyle(.body).foregroundStyle(AppColor.textPrimary) } icon: {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(AppColor.white, AppGradient.cobalt)
                        .accessibilityHidden(true)
                }
            }
        }
        .padding(.horizontal, Spacing.gutter)
    }
}
