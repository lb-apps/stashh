//
//  SectionHeadline.swift
//  Stashh
//

import SwiftUI

struct SectionHeadline: View {
    let title: LocalizedStringResource
    let showsChevron: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
            Text(title)
                .textStyle(.title2)
                .foregroundStyle(AppColor.textPrimary)
            if showsChevron {
                Image(systemName: "chevron.forward")
                    .font(.headline)
                    .foregroundStyle(AppColor.textTertiary)
                    .accessibilityHidden(true)
            }
            Spacer(minLength: 0)
        }
        .frame(minHeight: showsChevron ? Spacing.hitMin : nil)
        .accessibilityElement(children: .combine)
    }
}
