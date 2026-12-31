//
//  PaywallHeadline.swift
//  Stashh
//

import SwiftUI

/// What Premium is; after the purchase, the welcome.
struct PaywallHeadline: View {
    let isDone: Bool
    let dailyLimit: Int?

    var body: some View {
        VStack(spacing: Spacing.sm) {
            Text(isDone ? .premiumWelcome : .premiumHeadline)
                .textStyle(.title2.weight(.bold))
                .foregroundStyle(AppColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .overlay { if isDone { Confetti() } }
            if isDone, let dailyLimit {
                Text(.premiumWelcomeBody(dailyLimit))
                    .textStyle(.bodyLarge)
                    .foregroundStyle(AppColor.textSecondary)
                    .transition(.opacity)
            }
        }
        .contentTransition(.opacity)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
}
