//
//  OpenChip.swift
//  Stashh
//

import SwiftUI

/// Open or closed right now, on a photo's corner. Follows the clock by itself, so a grid does not
/// redraw every minute for it.
struct OpenChip: View {
    let place: Place

    var body: some View {
        TimelineView(.everyMinute) { context in
            if let isOpen = place.isOpen(at: context.date) {
                Text(isOpen ? .placeOpen : .placeClosed)
                    .textStyle(.nano)
                    .foregroundStyle(isOpen ? AppColor.textOpen : AppColor.textSecondary)
                    .padding(.horizontal, Spacing.md)
                    .padding(.vertical, Spacing.xs)
                    .background((isOpen ? AppGradient.openSign : AppGradient.closedSign), in: .capsule)
            }
        }
    }
}
