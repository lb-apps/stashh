//
//  PlanCardBackground.swift
//  Stashh
//

import SwiftUI

/// Both cards are white: the chosen one stands up, the other is only outlined.
struct PlanCardBackground: View {
    let isChosen: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: Radius.cardLarge)
            .fill(AppColor.surfaceCard)
            .elevation(.card, isOn: isChosen)
            .overlay {
                RoundedRectangle(cornerRadius: Radius.cardLarge)
                    .strokeBorder(isChosen ? AppColor.accent : AppColor.fillStrong, lineWidth: Spacing.hairline)
            }
    }
}
