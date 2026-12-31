//
//  HomeSkeleton.swift
//  Stashh
//

import SwiftUI

/// The shape of home while the first library ever loads.
struct HomeSkeleton: View {
    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(spacing: Spacing.xl), GridItem()], spacing: Spacing.section) {
                ForEach(0..<6, id: \.self) { _ in
                    VStack(alignment: .leading, spacing: Spacing.md) {
                        RoundedRectangle(cornerRadius: Radius.cta)
                            .fill(AppColor.fill)
                            .aspectRatio(1, contentMode: .fit)
                        Capsule().fill(AppColor.fill).frame(width: 110, height: 14)
                        Capsule().fill(AppColor.fill).frame(width: 80, height: 12)
                    }
                }
            }
            .padding(Spacing.gutter)
            .phaseAnimator([1, 0.55]) { view, opacity in
                view.opacity(opacity)
            } animation: { _ in .easeInOut(duration: 0.9) }
        }
        .scrollDisabled(true)
        .accessibilityElement()
        .accessibilityLabel(Text(.commonLoading))
    }
}
